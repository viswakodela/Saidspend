/// Turns what the user says into text, on the device. The real one uses `SpeechAnalyzer`
/// on iOS 26 (#35); debug builds use `DemoSpeechTranscriber` and tests use `FakeSpeechTranscriber`.
protocol SpeechTranscriber {
    /// Turns the mic on and returns a stream of updates.
    ///
    /// An `AsyncStream` is a list whose items arrive over time instead of all at once.
    /// The caller reads it with `for await update in stream { … }`: the loop body runs once
    /// for each item as it arrives, and waits in between. For example, while the user says
    /// "Lunch twelve dollars", the stream sends `.audioLevel(0.4)`, then
    /// `.transcript("Lunch")`, then `.transcript("Lunch twelve")`, and so on.
    ///
    /// The stream ends, and the caller's loop finishes, when `stop()` is called or the
    /// session ends by itself, such as a phone call. Throws instead of returning a stream
    /// when the mic can't be used, for example `.microphoneOff`.
    func start() async throws(ListeningError) -> AsyncStream<TranscriberUpdate>

    /// Turns the mic off and ends the stream.
    func stop() async
}

/// One change while listening.
enum TranscriberUpdate: Equatable {
    /// Everything heard so far, replacing the last transcript.
    case transcript(Transcript)

    /// How loud the mic is right now, from 0 (silence) to 1.
    case audioLevel(Double)
}

/// Stands in for the real transcriber until it exists (#35). Release builds hide the mic,
/// so this is never reached; if it were, the sheet would show "Voice is getting ready".
struct NotReadySpeechTranscriber: SpeechTranscriber {
    func start() async throws(ListeningError) -> AsyncStream<TranscriberUpdate> {
        throw .notReady
    }

    func stop() async {}
}
