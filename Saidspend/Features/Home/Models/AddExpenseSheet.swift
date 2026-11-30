enum AddExpenseSheet: String, Identifiable {
    case voice
    case manualEntry

    var id: String {
        rawValue
    }
}
