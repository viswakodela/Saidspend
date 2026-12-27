import MobileDesignSystem
import SaidspendRepository
import SwiftUI

extension View {
    /// Lets an expense's row be swiped to delete it. The `ScrollView` needs `.swipeToDeleteContainer()`.
    func swipeToDelete(
        _ expense: Expense,
        with deletion: ExpenseDeletion
    ) -> some View {
        swipeToDelete(String(localized: .expensesDelete)) {
            Task {
                await deletion.onUserDidTapDelete(expense)
            }
        }
    }

    /// Shows "Expense deleted" with Undo at the bottom, and an alert when deleting or Undo fails.
    /// `offset` moves the message down.
    func expenseDeletionMessages(
        for deletion: ExpenseDeletion,
        offset: CGFloat = 0
    ) -> some View {
        modifier(ExpenseDeletionMessagesModifier(deletion: deletion, offset: offset))
    }
}

private struct ExpenseDeletionMessagesModifier: ViewModifier {
    @Bindable var deletion: ExpenseDeletion
    let offset: CGFloat

    func body(content: Content) -> some View {
        content
            .glassMessage(
                item: $deletion.deletedExpense,
                message: String(localized: .expensesDeletedMessage),
                actionTitle: String(localized: .expensesDeletedUndo),
                offset: offset
            ) { expense in
                undoDelete(expense)
            }
            // With no buttons of its own, an alert shows OK.
            .alert(String(localized: .expensesDeleteErrorTitle), isPresented: $deletion.isShowingDeleteError) {}
            .alert(
                String(localized: .expensesUndoErrorTitle),
                isPresented: $deletion.isShowingUndoError,
                presenting: deletion.expenseNotRestored
            ) { expense in
                Button(String(localized: .expensesUndoErrorCancel), role: .cancel) {}
                Button(String(localized: .expensesUndoErrorTryAgain)) {
                    undoDelete(expense)
                }
            }
    }

    private func undoDelete(_ expense: Expense) {
        Task {
            await deletion.onUserDidUndoDelete(expense)
        }
    }
}
