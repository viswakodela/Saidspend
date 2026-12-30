import SaidspendPreviews
import SaidspendRepository
import SaidspendShared
import SwiftUI

struct ExpenseDetailView: View {
    @Environment(Repositories.self) private var repositories
    let expense: Expense
    /// The list's own, so its message with Undo shows there after a delete.
    let deletion: ExpenseDeletionState

    var body: some View {
        ExpenseDetailContentView(
            repositories: repositories,
            expense: expense,
            deletion: deletion
        )
    }
}

#if DEBUG
private let previewCategory: ExpenseCategory = ExpenseCategory(
    name: BuiltInCategory.foodAndDining.name,
    symbolName: BuiltInCategory.foodAndDining.symbolName,
    sortOrder: 0,
    builtIn: .foodAndDining
)

private let spokenExpense: Expense = Expense(
    title: "Dinner",
    amount: 42.50,
    currencyCode: "USD",
    place: "Sakura Sushi",
    date: .now,
    category: previewCategory,
    source: .voice,
    spokenText: "Spent forty-two fifty on dinner at Sakura Sushi"
)

private let typedExpense: Expense = Expense(
    title: "Dinner",
    amount: 42.50,
    currencyCode: "USD",
    place: "Sakura Sushi",
    date: .now,
    category: previewCategory
)

private struct ExpenseDetailPreviewView: View {
    @Environment(Repositories.self) private var repositories
    let expense: Expense

    var body: some View {
        NavigationStack {
            ExpenseDetailView(expense: expense, deletion: ExpenseDeletionState(expenses: repositories.expenses))
        }
    }
}

#Preview("Added by voice") {
    PreviewStoreView {
        ExpenseDetailPreviewView(expense: spokenExpense)
    }
}

#Preview("Typed, dark") {
    PreviewStoreView {
        ExpenseDetailPreviewView(expense: typedExpense)
    }
    .preferredColorScheme(.dark)
}
#endif
