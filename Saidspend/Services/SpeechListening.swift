/// Something that happened while listening, in the order the voice sheet needs it.
nonisolated enum ListeningEvent: Sendable {
    /// The mic is on. The permission prompt and setup are over, so time limits count from here.
    case started

    /// Everything heard so far, sent each time it changes.
    case heard(Transcript)
}

/// Listens to the mic. `SpeechListener` is the real one; tests send the events themselves.
protocol SpeechListening {
    /// Turns the mic on until the task reading the stream is cancelled.
    ///
    /// Throws `ListeningError.microphoneOff` when the mic isn't allowed, and
    /// `ListeningError.notReady` when the speech model can't be used yet.
    func events() -> AsyncThrowingStream<ListeningEvent, any Error>
}
