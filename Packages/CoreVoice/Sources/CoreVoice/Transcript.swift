/// The words heard so far on the Listening step.
public struct Transcript: Equatable {
    /// Words speech recognition is sure of. They won't change.
    public let settledText: String

    /// The latest words, which can still change as more is heard. Shown fainter.
    public let inProgressText: String

    public static let empty: Transcript = Transcript(
        settledText: "",
        inProgressText: ""
    )

    public init(
        settledText: String,
        inProgressText: String
    ) {
        self.settledText = settledText
        self.inProgressText = inProgressText
    }

    public var isEmpty: Bool {
        settledText.isEmpty && inProgressText.isEmpty
    }

    /// Everything heard, settled and in-progress words together.
    public var fullText: String {
        [settledText, inProgressText]
            .filter { text in
                !text.isEmpty
            }
            .joined(separator: " ")
    }
}
