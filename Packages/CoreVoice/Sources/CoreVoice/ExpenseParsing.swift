import Foundation
import SaidspendRepository

/// Works out the expenses in what was said. `ExpenseParser` is the real one; tests answer
/// themselves.
public protocol ExpenseParsing {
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
