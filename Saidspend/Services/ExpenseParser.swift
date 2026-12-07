/// Picks the expenses out of what was said. It returns the phrases as spoken; Swift code
/// works out the values (docs/VOICE.md). The real one uses Foundation Models (#36);
/// debug builds use `DemoExpenseParser` and tests use `FakeExpenseParser`.
protocol ExpenseParser {
    /// For example: "Spent forty-two fifty on dinner at Sakura Sushi on Tuesday" gives one
    /// expense with what "Dinner", amount "forty-two fifty", date "on Tuesday" and place
    /// "Sakura Sushi". An empty list means nothing usable was heard.
    func parse(_ text: String) async throws -> [SpokenExpense]
}

/// Stands in for the real parser until it exists (#36). It finds nothing, so the sheet
/// shows "Didn't catch that". Release builds hide the mic, so it's never reached.
struct NotReadyExpenseParser: ExpenseParser {
    func parse(_ text: String) async throws -> [SpokenExpense] {
        []
    }
}
