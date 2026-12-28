import Foundation
import OSLog
import SaidspendRepository

/// Deletes expenses and brings back the last one, for every screen that lists them. The screen's
/// view model holds one, and `.expenseDeletionMessages(for:)` shows its messages.
@Observable
final class ExpenseDeletion {
    // MARK: - State

    /// The last deleted expense, while the message offers to undo it.
    var deletedExpense: Expense?
    var isShowingDeleteError: Bool = false
    var isShowingUndoError: Bool = false
    /// The expense Undo couldn't bring back, for trying again.
    private(set) var expenseNotRestored: Expense?

    // MARK: - Dependencies

    private let expenses: any ExpenseRepository

    // MARK: - Constants

    private static let logger: Logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "Saidspend",
        category: "ExpenseDeletion"
    )

    // MARK: - Init

    init(expenses: any ExpenseRepository) {
        self.expenses = expenses
    }

    // MARK: - User actions

    func onUserDidTapDelete(_ expense: Expense) async {
        do {
            deletedExpense = try await expenses.delete(expense.id)
        } catch {
            Self.logger.error("The expense couldn't be deleted: \(error)")
            isShowingDeleteError = true
        }
    }

    func onUserDidUndoDelete(_ expense: Expense) async {
        deletedExpense = nil
        do {
            try await expenses.restore(expense)
        } catch {
            Self.logger.error("The deleted expense couldn't be restored: \(error)")
            expenseNotRestored = expense
            isShowingUndoError = true
        }
    }
}

// Compared by identity, so a route can carry the list's own one to the expense screen.
extension ExpenseDeletion: Hashable {
    nonisolated static func == (lhs: ExpenseDeletion, rhs: ExpenseDeletion) -> Bool {
        lhs === rhs
    }

    nonisolated func hash(into hasher: inout Hasher) {
        hasher.combine(ObjectIdentifier(self))
    }
}
