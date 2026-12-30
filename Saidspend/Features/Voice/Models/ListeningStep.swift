import CoreVoice

/// What the voice sheet is showing. The sheet stays open and moves between
/// these steps, growing when a step needs more room (see docs/VOICE.md).
enum ListeningStep: Equatable {
    /// The mic is on and the words appear as they are heard.
    case listening

    /// The words are being turned into expenses.
    case understanding

    /// The expenses that were heard, to check and save.
    case confirm

    /// Nothing usable was heard. The user can try again or type instead.
    case notUnderstood

    /// The mic or the on-device model can't be used, and why.
    case error(ListeningError)
}
