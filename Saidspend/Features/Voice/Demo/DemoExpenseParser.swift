#if DEBUG
/// Hears any sentence as one dinner at Sakura Sushi, instead of asking the model.
/// Debug builds use it until the real parser exists (#36).
struct DemoExpenseParser: ExpenseParser {
    func parse(_ text: String) async throws -> [SpokenExpense] {
        [
            SpokenExpense(
                what: "Dinner",
                amount: "forty-two fifty",
                date: "on Tuesday",
                category: "dinner",
                place: "Sakura Sushi"
            ),
        ]
    }
}
#endif
