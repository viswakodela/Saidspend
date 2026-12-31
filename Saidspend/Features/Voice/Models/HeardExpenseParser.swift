import CoreVoice
import Foundation
import SaidspendRepository

/// Works out the expenses in what was said. `HeardExpenseParser` is the real one; tests answer
/// themselves.
protocol ExpenseParsing {
    /// The expenses ready for the confirm card, or none when nothing usable was heard.
    /// `startedListeningAt` is what "today" and "yesterday" count from.
    ///
    /// Throws when the model can't answer.
    func heardExpenses(
        in spokenText: String,
        startedListeningAt: Date,
        categories: [ExpenseCategory]
    ) async throws -> [HeardExpense]
}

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
