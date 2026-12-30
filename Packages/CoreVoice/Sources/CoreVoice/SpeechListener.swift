import AVFoundation
import Foundation
import Speech

/// Listens to the mic. `SpeechListener` is the real one; tests send the events themselves.
public protocol SpeechListening {
    /// Turns the mic on until the task reading the stream is cancelled.
    ///
    /// Throws `ListeningError.microphoneOff` when the mic isn't allowed, and
    /// `ListeningError.notReady` when the speech model can't be used yet.
    func events() -> AsyncThrowingStream<ListeningEvent, any Error>
}

/// Listens to the mic and turns what the user says into words, all on the device, with
/// Apple's `SpeechAnalyzer`.
///
/// Three Apple pieces work together:
/// - `AVAudioEngine` hands over the mic's sound in small chunks, many times a second.
/// - Each chunk is converted to the format the speech model wants and fed to `SpeechAnalyzer`.
/// - Apple's `SpeechTranscriber` module, inside the analyzer, sends back the words it hears.
///
/// The class itself exists on every iOS version, so the view model can hold one. Before
/// iOS 26 it only says voice isn't ready.
public final class SpeechListener: SpeechListening {
    // Audio objects can have several connection points, called buses, numbered from 0.
    // The mic's input node has only one.
    private static let micBus: AVAudioNodeBus = 0

    // How many samples we'd like in each chunk from the mic: at 48,000 samples a second,
    // about 0.085 s of sound, so roughly 12 chunks a second. iOS may hand over a slightly
    // different number, which is fine.
    private static let samplesPerChunk: AVAudioFrameCount = 4096

    public init() {}

    /// For example, while the user says "Lunch twelve dollars", the stream sends `started`,
    /// then `heard` with ("", "Lunch"), ("", "Lunch twelve") and ("Lunch twelve dollars", ""):
    /// words start in progress, and move to settled once the model is sure of them. In between,
    /// it sends a `level` for each chunk of sound.
    public func events() -> AsyncThrowingStream<ListeningEvent, any Error> {
        // `AsyncThrowingStream { continuation in … }` makes a stream and hands over its
        // sending end: `yield(_:)` sends an event to the reader, `finish()` ends the
        // stream. The work runs in its own task, and the reader stopping (its task was
        // cancelled, such as the sheet closing) cancels that task, which turns the mic off.
        AsyncThrowingStream { continuation in
            guard #available(iOS 26, *) else {
                continuation.finish(throwing: ListeningError.notReady)
                return
            }
            let listening: Task<Void, Never> = Task {
                do {
                    try await listen(sendingTo: continuation)
                    logVoice("listening ended")
                    continuation.finish()
                } catch {
                    logVoice("listening failed: \(String(describing: error))")
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in
                listening.cancel()
            }
        }
    }

    // MARK: - Helpers

    @available(iOS 26, *)
    private func listen(sendingTo continuation: AsyncThrowingStream<ListeningEvent, any Error>.Continuation) async throws {
        let isMicAllowed: Bool = await AVAudioApplication.requestRecordPermission()
        logVoice("1 mic allowed: \(isMicAllowed)")
        guard isMicAllowed else {
            throw ListeningError.microphoneOff
        }
        let transcriber: SpeechTranscriber = try await makeTranscriber()
        // Output format: what the speech model reads, such as 16 kHz, 1 channel, 16-bit
        // whole numbers. The converter turns each mic chunk into this.
        guard let outputFormat = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [transcriber]) else {
            logVoice("4 no outputFormat")
            throw ListeningError.notReady
        }
        logVoice("4 outputFormat: \(outputFormat)")

        let interruptionObservers: [any NSObjectProtocol] = AudioInterruption.notificationNames.map { name in
            NotificationCenter.default.addObserver(
                forName: name,
                object: nil,
                queue: nil,
                using: Self.endWhenInterrupted(continuation)
            )
        }
        defer {
            for observer in interruptionObservers {
                NotificationCenter.default.removeObserver(observer)
            }
        }

        try await Self.turnOnAudioSession()
        logVoice("5 audio session active")

        // A pipe for the mic's chunks, with two ends:
        // - `audioContinuation` is the end we write into: the tap calls `yield(_:)` with
        //   each converted chunk.
        // - `audioInput` is the end that's read. We don't read it ourselves: we hand it to
        //   `analyzer.start(inputSequence:)`, and the analyzer runs its own
        //   `for await chunk in audioInput` loop inside Apple's code.
        let (audioInput, audioContinuation) = AsyncStream.makeStream(of: AnalyzerInput.self)
        let analyzer: SpeechAnalyzer = SpeechAnalyzer(modules: [transcriber])
        try await analyzer.start(inputSequence: audioInput)
        logVoice("6 analyzer started")

        let engine: AVAudioEngine = AVAudioEngine()
        do {
            // Input format: what the mic records in, such as 48 kHz, 1 channel, 32-bit
            // decimals. Apple calls it the input node's *output* format, because it's what
            // comes out of the mic.
            let inputFormat: AVAudioFormat = engine.inputNode.outputFormat(forBus: Self.micBus)
            logVoice("7 inputFormat: \(inputFormat)")
            guard let converter = AudioChunkConverter(
                inputFormat: inputFormat,
                outputFormat: outputFormat
            ) else {
                logVoice("7 no converter from inputFormat to outputFormat")
                throw ListeningError.notReady
            }
            engine.inputNode.installTap(
                onBus: Self.micBus,
                bufferSize: Self.samplesPerChunk,
                format: inputFormat,
                block: Self.sendChunks(
                    through: converter,
                    to: audioContinuation,
                    sendingLevelsTo: continuation
                )
            )
            engine.prepare()
            try engine.start()
            logVoice("8 engine started")
            continuation.yield(.started)
            try await withTaskCancellationHandler {
                try await readWords(from: transcriber, sendingTo: continuation)
            } onCancel: {
                logVoice("cancelled: stopping")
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

    // Picks the speech model for the phone's language. When it isn't on the phone yet, starts
    // its download and throws `notReady` right away, so the sheet never says "Listening"
    // while nothing listens. The download carries on after the sheet closes.
    @available(iOS 26, *)
    private func makeTranscriber() async throws -> SpeechTranscriber {
        let supportedLocale: Locale? = await SpeechTranscriber.supportedLocale(equivalentTo: Locale.current)
        logVoice("2 phone locale: \(Locale.current.identifier), model locale: \(supportedLocale?.identifier ?? "none")")
        guard let locale = supportedLocale else {
            throw ListeningError.notReady
        }
        let transcriber: SpeechTranscriber = SpeechTranscriber(
            locale: locale,
            transcriptionOptions: [],
            reportingOptions: [.volatileResults],
            attributeOptions: []
        )
        let download: AssetInstallationRequest?
        do {
            // nil means the model is already on the phone. Asking also reserves the language
            // for this app, so the status is checked after it: a model another app downloaded
            // can be used right away.
            download = try await AssetInventory.assetInstallationRequest(supporting: [transcriber])
        } catch {
            logVoice("3 model can't be installed: \(error)")
            throw ListeningError.notReady
        }
        let status: AssetInventory.Status = await AssetInventory.status(forModules: [transcriber])
        logVoice("3 model status: \(String(describing: status))")
        guard let download, status != .installed else {
            return transcriber
        }
        Task {
            do {
                logVoice("3 downloading model")
                try await download.downloadAndInstall()
                logVoice("3 model downloaded")
            } catch {
                // Such as being offline. iOS tries again later by itself.
                logVoice("3 model download failed: \(error)")
            }
        }
        throw ListeningError.notReady
    }

    // Runs once for each result the speech model sends, and waits in between. The loop ends
    // when the analyzer finishes, such as when listening is cancelled.
    @available(iOS 26, *)
    private func readWords(
        from transcriber: SpeechTranscriber,
        sendingTo continuation: AsyncThrowingStream<ListeningEvent, any Error>.Continuation
    ) async throws {
        var builder: TranscriptBuilder = TranscriptBuilder()
        logVoice("9 waiting for words")
        for try await result in transcriber.results {
            let text: String = String(result.text.characters)
            logVoice("9 result final: \(result.isFinal), text: \(text)")
            let transcript: Transcript = builder.add(
                text,
                isFinal: result.isFinal
            )
            continuation.yield(.heard(transcript))
        }
        logVoice("9 results ended")
    }

    @available(iOS 26, *)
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

    // Ending the stream also cancels the listening task (`onTermination`), which turns the mic
    // off. iOS may post these notifications on any thread, so the block is built in a
    // `nonisolated` function, like `sendChunks` below.
    private nonisolated static func endWhenInterrupted(
        _ continuation: AsyncThrowingStream<ListeningEvent, any Error>.Continuation
    ) -> @Sendable (Notification) -> Void {
        { notification in
            guard AudioInterruption.hasStarted(in: notification) else {
                return
            }
            logVoice("interrupted: \(notification.name.rawValue)")
            continuation.yield(.interrupted)
            continuation.finish()
        }
    }

    // The engine calls this block on its own audio thread, not the main thread, many times
    // a second. The app makes everything main-thread by default, and a main-thread block
    // called from the audio thread crashes, so it's built in a `nonisolated` function.
    @available(iOS 26, *)
    private nonisolated static func sendChunks(
        through converter: AudioChunkConverter,
        to audioContinuation: AsyncStream<AnalyzerInput>.Continuation,
        sendingLevelsTo continuation: AsyncThrowingStream<ListeningEvent, any Error>.Continuation
    ) -> AVAudioNodeTapBlock {
        { buffer, _ in
            continuation.yield(.level(SoundLevel.level(of: buffer)))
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
    // How many chunks have come in, for the debug logs.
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
            logVoice("chunk \(self.chunkCount): no output buffer")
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
            logVoice("chunk \(self.chunkCount): \(buffer.frameLength) samples in, \(output.frameLength) out, status \(status.rawValue)")
        }
        guard status != .error, conversionError == nil else {
            logVoice("chunk \(self.chunkCount) failed: \(String(describing: conversionError))")
            return nil
        }
        return output
    }
}
