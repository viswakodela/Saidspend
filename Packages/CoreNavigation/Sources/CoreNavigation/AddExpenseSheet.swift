public enum AddExpenseSheet: String, Identifiable {
    case voice

    /// The voice sheet explaining that voice isn't ready, opened from the dimmed mic.
    case voiceNotReady
    case manualEntry

    public var id: String {
        rawValue
    }
}
