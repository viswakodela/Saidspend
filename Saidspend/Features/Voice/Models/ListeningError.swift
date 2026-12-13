/// Why the voice sheet can't listen, shown on its error step.
enum ListeningError: Error, Equatable {
    /// The microphone or speech recognition isn't allowed. Open Settings can fix it.
    case microphoneOff

    /// The microphone is blocked by Screen Time or device management.
    /// Open Settings can't fix it, so the step only offers typing instead.
    case microphoneBlocked

    /// Apple Intelligence or the speech language is still downloading or is turned off.
    case notReady
}
