/// Something that happened while listening, in the order the voice sheet needs it.
public nonisolated enum ListeningEvent: Sendable {
    /// The mic is on. The permission prompt and setup are over, so time limits count from here.
    case started

    /// Everything heard so far, sent each time it changes.
    case heard(Transcript)

    /// How loud the latest chunk of sound was, from 0 (silence) to 1. Sent about 12 times a
    /// second while the mic is on, whether or not there are words.
    case level(Double)

    /// A call, Siri, an alarm or a headphone change took the mic away. Nothing more follows.
    case interrupted
}

/// Listens to the mic. `SpeechListener` is the real one; tests send the events themselves.
public protocol SpeechListening {
    /// Turns the mic on until the task reading the stream is cancelled.
    ///
    /// Throws `ListeningError.microphoneOff` when the mic isn't allowed, and
    /// `ListeningError.notReady` when the speech model can't be used yet.
    func events() -> AsyncThrowingStream<ListeningEvent, any Error>
}
