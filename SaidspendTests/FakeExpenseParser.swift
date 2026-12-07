@testable import Saidspend

/// Stands in for the model in tests. It returns the expenses it was given, or throws,
/// and remembers what it was asked to parse.
final class FakeExpenseParser: ExpenseParser {
    private(set) var parsedTexts: [String] = []

    private let spokenExpenses: [SpokenExpense]
    private let error: (any Error)?

    init(
        spokenExpenses: [SpokenExpense] = [],
        error: (any Error)? = nil
    ) {
        self.spokenExpenses = spokenExpenses
        self.error = error
    }

    func parse(_ text: String) async throws -> [SpokenExpense] {
        parsedTexts.append(text)
        if let error {
            throw error
        }
        return spokenExpenses
    }
}
