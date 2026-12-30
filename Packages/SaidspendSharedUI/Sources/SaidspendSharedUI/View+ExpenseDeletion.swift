import MobileDesignSystem
import SaidspendRepository
import SaidspendShared
import SwiftUI

extension View {
    /// Lets an expense's row be swiped to delete it. The `ScrollView` needs `.swipeToDeleteContainer()`.
    public func swipeToDelete(
        _ expense: Expense,
        with deletion: ExpenseDeletionState
    ) -> some View {
        swipeToDelete(String(localized: .expensesDelete)) {
            Task {
                await deletion.onUserDidTapDelete(expense)
            }
        }
    }

    /// Shows "Expense deleted" with Undo at the bottom, an alert when deleting or Undo fails, and
    /// the question about which ones to delete when an expense repeats.
    /// `offset` moves the message down.
    public func expenseDeletionMessages(
        for deletion: ExpenseDeletionState,
        offset: CGFloat = 0
    ) -> some View {
        modifier(ExpenseDeletionMessagesModifier(deletion: deletion, offset: offset))
    }
}

private struct ExpenseDeletionMessagesModifier: ViewModifier {
    @Bindable var deletion: ExpenseDeletionState
    let offset: CGFloat

    func body(content: Content) -> some View {
        content
            .glassMessage(
                item: $deletion.deletedExpense,
                message: String(localized: .expensesDeletedMessage),
                actionTitle: String(localized: .expensesDeletedUndo),
                offset: offset
            ) { deleted in
                undoDelete(deleted)
            }
            .repeatingExpenseAlert(
                String(localized: CommonStrings.repeatingDeleteTitle),
                message: deletion.repeatsMessage,
                role: .destructive,
                isPresented: $deletion.isAskingWhichToDelete,
                onlyThisOne: deleteOnlyThisOne,
                thisAndLater: deleteThisAndLater
            )
            // With no buttons of its own, an alert shows OK.
            .alert(String(localized: CommonStrings.expensesDeleteErrorTitle), isPresented: $deletion.isShowingDeleteError) {}
            .alert(
                String(localized: .expensesUndoErrorTitle),
                isPresented: $deletion.isShowingUndoError,
                presenting: deletion.expenseNotRestored
            ) { deleted in
                Button(String(localized: .expensesUndoErrorCancel), role: .cancel) {}
                Button(String(localized: .expensesUndoErrorTryAgain)) {
                    undoDelete(deleted)
                }
            }
    }

    private func deleteOnlyThisOne() {
        guard let expense = deletion.expenseToDelete else {
            return
        }
        Task {
            await deletion.onUserDidDeleteOnlyThisOne(expense)
        }
    }

    private func deleteThisAndLater() {
        guard let expense = deletion.expenseToDelete else {
            return
        }
        Task {
            await deletion.onUserDidDeleteThisAndLater(expense)
        }
    }

    private func undoDelete(_ deleted: DeletedExpense) {
        Task {
            await deletion.onUserDidUndoDelete(deleted)
        }
    }
}
