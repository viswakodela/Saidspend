import Foundation
import OSLog
import SaidspendRepository
import SaidspendShared

/// Deletes expenses and brings back the last one, for every screen that lists them. The screen's
/// view model holds one, and `.expenseDeletionMessages(for:)` shows its messages.
@Observable
final class ExpenseDeletion {
    // MARK: - State

    /// What was deleted last, while the message offers to undo it.
    var deletedExpense: DeletedExpense?
    var isShowingDeleteError: Bool = false
    var isShowingUndoError: Bool = false
    /// True while asking whether to delete only this one, or this and all later ones.
    var isAskingWhichToDelete: Bool = false
    /// The expense that question is about.
    private(set) var expenseToDelete: Expense?
    /// How often it repeats, for under the question.
    private(set) var repeatsMessage: String = ""
    /// What Undo couldn't bring back, for trying again.
    private(set) var expenseNotRestored: DeletedExpense?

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

    /// Deletes the expense. One that repeats asks which ones first.
    func onUserDidTapDelete(_ expense: Expense) async {
        do {
            guard let repeatingExpense = try await expenses.repeatingExpense(of: expense) else {
                await onUserDidDeleteOnlyThisOne(expense)
                return
            }
            expenseToDelete = expense
            repeatsMessage = repeatingExpense.schedule.frequency.sentence(for: expense.displayName)
            isAskingWhichToDelete = true
        } catch {
            showDeleteError(error)
        }
    }

    func onUserDidDeleteOnlyThisOne(_ expense: Expense) async {
        do {
            deletedExpense = .one(try await expenses.delete(expense.id))
        } catch {
            showDeleteError(error)
        }
    }

    func onUserDidDeleteThisAndLater(_ expense: Expense) async {
        do {
            deletedExpense = .thisAndLater(try await expenses.deleteThisAndLater(expense.id))
        } catch {
            showDeleteError(error)
        }
    }

    func onUserDidUndoDelete(_ deleted: DeletedExpense) async {
        deletedExpense = nil
        do {
            switch deleted {
            case let .one(expense):
                try await expenses.restore(expense)
            case let .thisAndLater(repeatingExpense):
                try await expenses.restore(repeatingExpense)
            }
        } catch {
            Self.logger.error("The deleted expense couldn't be restored: \(error)")
            expenseNotRestored = deleted
            isShowingUndoError = true
        }
    }

    // MARK: - Helpers

    private func showDeleteError(_ error: any Error) {
        Self.logger.error("The expense couldn't be deleted: \(error)")
        isShowingDeleteError = true
    }
}

/// What one delete removed, so Undo can bring it all back.
nonisolated enum DeletedExpense: Identifiable, Hashable, Sendable {
    case one(Expense)
    case thisAndLater(DeletedRepeatingExpense)

    var id: UUID {
        switch self {
        case let .one(expense):
            expense.id
        case let .thisAndLater(deleted):
            deleted.repeatingExpense.id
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
