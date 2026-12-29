import Foundation

/// Builds the transcript from the speech model's results, one result at a time.
///
/// Each result is either a guess that can still change, or a new piece of words the model
/// is sure of (final). Final pieces add up; the latest guess replaces the one before it.
/// For example: "Lunch" (guess), "Lunch twelve" (guess), "Lunch twelve" (final),
/// "dollars" (guess) gives settled "Lunch twelve" and in progress "dollars".
struct TranscriptBuilder {
    private var settledPieces: [String] = []

    /// Adds one result and returns everything heard so far.
    mutating func add(
        _ text: String,
        isFinal: Bool
    ) -> Transcript {
        let words: String = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard isFinal else {
            return Transcript(
                settledText: settledText,
                inProgressText: words
            )
        }
        if !words.isEmpty {
            settledPieces.append(words)
        }
        return Transcript(
            settledText: settledText,
            inProgressText: ""
        )
    }

    // MARK: - Helpers

    private var settledText: String {
        settledPieces.joined(separator: " ")
    }
}
