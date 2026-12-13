import AVFoundation
import Foundation
import Speech

/// Listens to the mic and turns what the user says into words, all on the device, with
/// Apple's `SpeechAnalyzer`.
///
/// Three Apple pieces work together:
/// - `AVAudioEngine` hands over the mic's sound in small chunks, many times a second.
/// - Each chunk is converted to the format the speech model wants and fed to `SpeechAnalyzer`.
/// - Apple's `SpeechTranscriber` module, inside the analyzer, sends back the words it hears.
@available(iOS 26, *)
final class SpeechListener {
    // Audio objects can have several connection points, called buses, numbered from 0.
    // The mic's input node has only one.
    private static let micBus: AVAudioNodeBus = 0

    // How many samples we'd like in each chunk from the mic: at 48,000 samples a second,
    // about 0.085 s of sound, so roughly 12 chunks a second. iOS may hand over a slightly
    // different number, which is fine.
    private static let samplesPerChunk: AVAudioFrameCount = 4096

    /// Turns the mic on and sends everything heard so far each time it changes, until the
    /// task reading the stream is cancelled.
    ///
    /// For example, while the user says "Lunch twelve dollars", the stream sends
    /// ("", "Lunch"), then ("", "Lunch twelve"), then ("Lunch twelve dollars", ""): words
    /// start in progress, and move to settled once the model is sure of them.
    ///
    /// Throws `ListeningError.microphoneOff` when the mic isn't allowed, and
    /// `ListeningError.notReady` when the speech model can't be used yet.
    func transcripts() -> AsyncThrowingStream<Transcript, any Error> {
        // `AsyncThrowingStream { continuation in … }` makes a stream and hands over its
        // sending end: `yield(_:)` sends a transcript to the reader, `finish()` ends the
        // stream. The work runs in its own task, and the reader stopping (its task was
        // cancelled, such as the sheet closing) cancels that task, which turns the mic off.
        AsyncThrowingStream { continuation in
            let listening: Task<Void, Never> = Task {
                do {
                    try await listen(sendingTo: continuation)
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in
                listening.cancel()
            }
        }
    }

    // MARK: - Helpers

    private func listen(sendingTo continuation: AsyncThrowingStream<Transcript, any Error>.Continuation) async throws {
        guard await AVAudioApplication.requestRecordPermission() else {
            throw ListeningError.microphoneOff
        }
        let transcriber: SpeechTranscriber = try await makeTranscriber()
        // Output format: what the speech model reads, such as 16 kHz, 1 channel, 16-bit
        // whole numbers. The converter turns each mic chunk into this.
        guard let outputFormat = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [transcriber]) else {
            throw ListeningError.notReady
        }

        let session: AVAudioSession = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement)
        try session.setActive(true, options: .notifyOthersOnDeactivation)

        // The mic's chunks go in this stream, and the analyzer reads them from it.
        let (audioInput, audioContinuation) = AsyncStream.makeStream(of: AnalyzerInput.self)
        let analyzer: SpeechAnalyzer = SpeechAnalyzer(modules: [transcriber])
        try await analyzer.start(inputSequence: audioInput)

        let engine: AVAudioEngine = AVAudioEngine()
        do {
            // Input format: what the mic records in, such as 48 kHz, 1 channel, 32-bit
            // decimals. Apple calls it the input node's *output* format, because it's what
            // comes out of the mic.
            let inputFormat: AVAudioFormat = engine.inputNode.outputFormat(forBus: Self.micBus)
            guard let converter = AudioChunkConverter(
                inputFormat: inputFormat,
                outputFormat: outputFormat
            ) else {
                throw ListeningError.notReady
            }
            engine.inputNode.installTap(
                onBus: Self.micBus,
                bufferSize: Self.samplesPerChunk,
                format: inputFormat,
                block: Self.sendChunks(through: converter, to: audioContinuation)
            )
            engine.prepare()
            try engine.start()
            try await withTaskCancellationHandler {
                try await readWords(from: transcriber, sendingTo: continuation)
            } onCancel: {
                // Ending the mic's stream and the analyzer ends `transcriber.results`,
                // so `readWords` returns.
                audioContinuation.finish()
                Task {
                    await analyzer.cancelAndFinishNow()
                }
            }
        } catch {
            stop(engine, session: session, audioContinuation: audioContinuation)
            await analyzer.cancelAndFinishNow()
            throw error
        }
        stop(engine, session: session, audioContinuation: audioContinuation)
    }

    // Picks the speech model for the phone's language and downloads it the first time.
    private func makeTranscriber() async throws -> SpeechTranscriber {
        guard let locale = await SpeechTranscriber.supportedLocale(equivalentTo: Locale.current) else {
            throw ListeningError.notReady
        }
        let transcriber: SpeechTranscriber = SpeechTranscriber(
            locale: locale,
            transcriptionOptions: [],
            reportingOptions: [.volatileResults],
            attributeOptions: []
        )
        // nil means the model is already on the phone.
        if let download = try await AssetInventory.assetInstallationRequest(supporting: [transcriber]) {
            try await download.downloadAndInstall()
        }
        return transcriber
    }

    // Each result is either a guess that can still change (not final) or words the model is
    // sure of (final). Final words add up; the latest guess replaces the one before it.
    // For example: "Lunch" (guess), "Lunch twelve" (guess), "Lunch twelve" (final),
    // "dollars" (guess) gives settled "Lunch twelve" and in progress "dollars".
    private func readWords(
        from transcriber: SpeechTranscriber,
        sendingTo continuation: AsyncThrowingStream<Transcript, any Error>.Continuation
    ) async throws {
        var settledParts: [String] = []
        for try await result in transcriber.results {
            let text: String = String(result.text.characters).trimmingCharacters(in: .whitespaces)
            let inProgressText: String
            if result.isFinal {
                if !text.isEmpty {
                    settledParts.append(text)
                }
                inProgressText = ""
            } else {
                inProgressText = text
            }
            continuation.yield(Transcript(
                settledText: settledParts.joined(separator: " "),
                inProgressText: inProgressText
            ))
        }
    }

    private func stop(
        _ engine: AVAudioEngine,
        session: AVAudioSession,
        audioContinuation: AsyncStream<AnalyzerInput>.Continuation
    ) {
        engine.stop()
        engine.inputNode.removeTap(onBus: Self.micBus)
        audioContinuation.finish()
        try? session.setActive(false, options: .notifyOthersOnDeactivation)
    }

    // The engine calls this block on its own audio thread, not the main thread, many times
    // a second. The app makes everything main-thread by default, and a main-thread block
    // called from the audio thread crashes, so it's built in a `nonisolated` function.
    private nonisolated static func sendChunks(
        through converter: AudioChunkConverter,
        to audioContinuation: AsyncStream<AnalyzerInput>.Continuation
    ) -> AVAudioNodeTapBlock {
        { buffer, _ in
            guard let converted = converter.convert(buffer) else {
                return
            }
            audioContinuation.yield(AnalyzerInput(buffer: converted))
        }
    }
}

/// Converts the mic's chunks (often 48 kHz) to the format the speech model wants
/// (often 16 kHz).
///
/// Only the engine's audio thread uses it, one chunk at a time, so it's never used from two
/// threads at once. That's what makes `@unchecked Sendable` safe here.
@available(iOS 26, *)
private nonisolated final class AudioChunkConverter: @unchecked Sendable {
    private let converter: AVAudioConverter
    // What the mic records in, such as 48 kHz.
    private let inputFormat: AVAudioFormat
    // What the speech model reads, such as 16 kHz.
    private let outputFormat: AVAudioFormat

    init?(
        inputFormat: AVAudioFormat,
        outputFormat: AVAudioFormat
    ) {
        guard let converter = AVAudioConverter(from: inputFormat, to: outputFormat) else {
            return nil
        }
        self.converter = converter
        self.inputFormat = inputFormat
        self.outputFormat = outputFormat
    }

    func convert(_ buffer: AVAudioPCMBuffer) -> AVAudioPCMBuffer? {
        // For example, 48 kHz in and 16 kHz out gives 1/3: 4096 samples in, about 1366 out.
        let ratio: Double = outputFormat.sampleRate / inputFormat.sampleRate
        let capacity: AVAudioFrameCount = AVAudioFrameCount((Double(buffer.frameLength) * ratio).rounded(.up))
        guard let output = AVAudioPCMBuffer(pcmFormat: outputFormat, frameCapacity: capacity) else {
            return nil
        }
        // The converter asks for input until it has enough; it gets this chunk once, then
        // hears "nothing more for now".
        var hasGivenChunk: Bool = false
        var conversionError: NSError?
        let status: AVAudioConverterOutputStatus = converter.convert(to: output, error: &conversionError) { _, inputStatus in
            if hasGivenChunk {
                inputStatus.pointee = .noDataNow
                return nil
            }
            hasGivenChunk = true
            inputStatus.pointee = .haveData
            return buffer
        }
        guard status != .error, conversionError == nil else {
            return nil
        }
        return output
    }
}
