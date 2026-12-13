import AVFoundation
import Foundation
import OSLog
import Speech

// Temporary, while #35 is debugged: traces each setup step (numbered as on the diagram) in
// Xcode's console. Filter the console by "[voice]". Remove once words show on the sheet.
nonisolated private let voiceLog: Logger = Logger(subsystem: "Saidspend", category: "Voice")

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
                    voiceLog.debug("[voice] listening ended")
                    continuation.finish()
                } catch {
                    voiceLog.error("[voice] listening failed: \(String(describing: error), privacy: .public)")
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
        let isMicAllowed: Bool = await AVAudioApplication.requestRecordPermission()
        voiceLog.debug("[voice] 1 mic allowed: \(isMicAllowed, privacy: .public)")
        guard isMicAllowed else {
            throw ListeningError.microphoneOff
        }
        let transcriber: SpeechTranscriber = try await makeTranscriber()
        // Output format: what the speech model reads, such as 16 kHz, 1 channel, 16-bit
        // whole numbers. The converter turns each mic chunk into this.
        guard let outputFormat = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [transcriber]) else {
            voiceLog.error("[voice] 4 no outputFormat")
            throw ListeningError.notReady
        }
        voiceLog.debug("[voice] 4 outputFormat: \(outputFormat, privacy: .public)")

        try await Self.turnOnAudioSession()
        voiceLog.debug("[voice] 5 audio session active")

        // A pipe for the mic's chunks, with two ends:
        // - `audioContinuation` is the end we write into: the tap calls `yield(_:)` with
        //   each converted chunk.
        // - `audioInput` is the end that's read. We don't read it ourselves: we hand it to
        //   `analyzer.start(inputSequence:)`, and the analyzer runs its own
        //   `for await chunk in audioInput` loop inside Apple's code.
        let (audioInput, audioContinuation) = AsyncStream.makeStream(of: AnalyzerInput.self)
        let analyzer: SpeechAnalyzer = SpeechAnalyzer(modules: [transcriber])
        try await analyzer.start(inputSequence: audioInput)
        voiceLog.debug("[voice] 6 analyzer started")

        let engine: AVAudioEngine = AVAudioEngine()
        do {
            // Input format: what the mic records in, such as 48 kHz, 1 channel, 32-bit
            // decimals. Apple calls it the input node's *output* format, because it's what
            // comes out of the mic.
            let inputFormat: AVAudioFormat = engine.inputNode.outputFormat(forBus: Self.micBus)
            voiceLog.debug("[voice] 7 inputFormat: \(inputFormat, privacy: .public)")
            guard let converter = AudioChunkConverter(
                inputFormat: inputFormat,
                outputFormat: outputFormat
            ) else {
                voiceLog.error("[voice] 7 no converter from inputFormat to outputFormat")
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
            voiceLog.debug("[voice] 8 engine started")
            try await withTaskCancellationHandler {
                try await readWords(from: transcriber, sendingTo: continuation)
            } onCancel: {
                voiceLog.debug("[voice] cancelled: stopping")
                // Ending the mic's stream and the analyzer ends `transcriber.results`,
                // so `readWords` returns.
                audioContinuation.finish()
                Task {
                    await analyzer.cancelAndFinishNow()
                }
            }
        } catch {
            await stop(engine, audioContinuation: audioContinuation)
            await analyzer.cancelAndFinishNow()
            throw error
        }
        await stop(engine, audioContinuation: audioContinuation)
    }

    // Picks the speech model for the phone's language and downloads it the first time.
    private func makeTranscriber() async throws -> SpeechTranscriber {
        let supportedLocale: Locale? = await SpeechTranscriber.supportedLocale(equivalentTo: Locale.current)
        voiceLog.debug("[voice] 2 phone locale: \(Locale.current.identifier, privacy: .public), model locale: \(supportedLocale?.identifier ?? "none", privacy: .public)")
        guard let locale = supportedLocale else {
            throw ListeningError.notReady
        }
        let transcriber: SpeechTranscriber = SpeechTranscriber(
            locale: locale,
            transcriptionOptions: [],
            reportingOptions: [.volatileResults],
            attributeOptions: []
        )
        let status: AssetInventory.Status = await AssetInventory.status(forModules: [transcriber])
        voiceLog.debug("[voice] 3 model status: \(String(describing: status), privacy: .public)")
        // nil means the model is already on the phone.
        if let download = try await AssetInventory.assetInstallationRequest(supporting: [transcriber]) {
            voiceLog.debug("[voice] 3 downloading model")
            try await download.downloadAndInstall()
            voiceLog.debug("[voice] 3 model downloaded")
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
        voiceLog.debug("[voice] 9 waiting for words")
        for try await result in transcriber.results {
            let text: String = String(result.text.characters).trimmingCharacters(in: .whitespaces)
            voiceLog.debug("[voice] 9 result final: \(result.isFinal, privacy: .public), text: \(text)")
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
        voiceLog.debug("[voice] 9 results ended")
    }

    private func stop(
        _ engine: AVAudioEngine,
        audioContinuation: AsyncStream<AnalyzerInput>.Continuation
    ) async {
        engine.stop()
        engine.inputNode.removeTap(onBus: Self.micBus)
        audioContinuation.finish()
        await Self.turnOffAudioSession()
    }

    // Turning the audio session on or off waits for iOS to set up the audio hardware, which
    // can take a moment and would freeze the screen if done on the main thread.
    // `@concurrent` runs these on a background thread instead. Apple's async
    // `activate(options:)` would do the same, but it needs iOS 27 and voice runs on iOS 26.
    @concurrent
    private nonisolated static func turnOnAudioSession() async throws {
        let session: AVAudioSession = AVAudioSession.sharedInstance()
        // `.record`: the app needs the mic. `.measurement`: no extra processing on the
        // sound, which suits speech recognition.
        try session.setCategory(.record, mode: .measurement)
        try session.setActive(true, options: .notifyOthersOnDeactivation)
    }

    @concurrent
    private nonisolated static func turnOffAudioSession() async {
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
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
    // Temporary, for the debug logs: how many chunks have come in.
    private var chunkCount: Int = 0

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
        chunkCount += 1
        guard let output = AVAudioPCMBuffer(pcmFormat: outputFormat, frameCapacity: capacity) else {
            voiceLog.error("[voice] chunk \(self.chunkCount, privacy: .public): no output buffer")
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
        // The first chunk, then every 50th (about every 4 s), so the console isn't flooded.
        if chunkCount == 1 || chunkCount.isMultiple(of: 50) {
            voiceLog.debug("[voice] chunk \(self.chunkCount, privacy: .public): \(buffer.frameLength, privacy: .public) samples in, \(output.frameLength, privacy: .public) out, status \(status.rawValue, privacy: .public)")
        }
        guard status != .error, conversionError == nil else {
            voiceLog.error("[voice] chunk \(self.chunkCount, privacy: .public) failed: \(String(describing: conversionError), privacy: .public)")
            return nil
        }
        return output
    }
}
