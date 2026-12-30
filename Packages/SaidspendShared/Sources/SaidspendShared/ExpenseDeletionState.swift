import Foundation
import OSLog
import SaidspendModels
import SaidspendRepository

/// Deletes expenses and brings back the last one. Each list of expenses has its own, and
/// `.expenseDeletionMessages(for:)` shows its messages.
@Observable
public final class ExpenseDeletionState {
    // MARK: - State

    /// What was deleted last, while the message offers to undo it.
    public var deletedExpense: DeletedExpense?
    public var isShowingDeleteError: Bool = false
    public var isShowingUndoError: Bool = false
    /// True while asking whether to delete only this one, or this and all later ones.
    public var isAskingWhichToDelete: Bool = false
    /// The expense that question is about.
    public private(set) var expenseToDelete: Expense?
    /// How often it repeats, for under the question.
    public private(set) var repeatsMessage: String = ""
    /// What Undo couldn't bring back, for trying again.
    public private(set) var expenseNotRestored: DeletedExpense?

    /// The expense a row opened last, until Undo is offered for it.
    private var openedExpenseID: Expense.ID?

    // MARK: - Dependencies

    private let expenses: any ExpenseRepository

    // MARK: - Constants

    private static let logger: Logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "Saidspend",
        category: "ExpenseDeletionState"
    )

    // MARK: - Init

    public init(expenses: any ExpenseRepository) {
        self.expenses = expenses
    }

    // MARK: - Entry point

    /// Offers Undo when the expense the list opened was deleted on its own screen. Call it when
    /// the list appears.
    public func onListAppear() async {
        guard let openedExpenseID,
              let deleted = await expenses.lastDeletedExpense(),
              deleted.contains(openedExpenseID) else {
            // Keeps the id: a list also appears during a swipe back that the user then cancels.
            return
        }
        self.openedExpenseID = nil
        deletedExpense = deleted
    }

    // MARK: - User actions

    /// Hides the last message, so it isn't back when the list is. Remembers the expense a row
    /// opens, or nil for any other screen.
    public func onUserDidLeaveList(for expense: Expense?) {
        deletedExpense = nil
        openedExpenseID = expense?.id
    }

    /// Deletes the expense. One that repeats asks which ones first.
    public func onUserDidTapDelete(_ expense: Expense) async {
        openedExpenseID = nil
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

    public func onUserDidDeleteOnlyThisOne(_ expense: Expense) async {
        do {
            deletedExpense = .one(try await expenses.delete(expense.id))
        } catch {
            showDeleteError(error)
        }
    }

    public func onUserDidDeleteThisAndLater(_ expense: Expense) async {
        do {
            deletedExpense = .thisAndLater(try await expenses.deleteThisAndLater(expense.id))
        } catch {
            showDeleteError(error)
        }
    }

    public func onUserDidUndoDelete(_ deleted: DeletedExpense) async {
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
