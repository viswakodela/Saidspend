/// The words heard so far on the Listening step.
struct VoiceTranscript: Equatable {
    /// Words speech recognition is sure of. They won't change.
    let settledText: String

    /// The latest words, which can still change as more is heard. Shown fainter.
    let inProgressText: String

    static let empty: VoiceTranscript = VoiceTranscript(
        settledText: "",
        inProgressText: ""
    )

    var isEmpty: Bool {
        settledText.isEmpty && inProgressText.isEmpty
    }
}
