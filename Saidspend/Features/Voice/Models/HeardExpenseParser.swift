import CoreVoice
import Foundation
import SaidspendRepository

/// Turns what was said into the confirm card's expenses: `ExpenseParser` picks out the words,
/// and `HeardExpense` works out the amount, date and category from them.
///
/// It exists on every iOS version, so the view model can hold one. Before iOS 26 it only
/// throws.
final class HeardExpenseParser: ExpenseParsing {
    func heardExpenses(
        in spokenText: String,
        startedListeningAt: Date,
        categories: [ExpenseCategory]
    ) async throws -> [HeardExpense] {
        guard #available(iOS 26, *) else {
            throw ListeningError.notReady
        }
        let spokenExpenses: [SpokenExpense] = try await ExpenseParser().parse(
            spokenText,
            categoryNames: categories.map(\.name)
        )
        return spokenExpenses.map { spokenExpense in
            HeardExpense(
                spokenExpense: spokenExpense,
                spokenText: spokenText,
                now: startedListeningAt,
                categories: categories
            )
        }
    }
}
