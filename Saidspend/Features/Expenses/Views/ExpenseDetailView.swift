import SaidspendPreviews
import SaidspendRepository
import SaidspendShared
import SwiftUI

struct ExpenseDetailView: View {
    @Environment(Repositories.self) private var repositories
    @Environment(ExpenseDeletionState.self) private var deletion
    let expenseID: Expense.ID

    var body: some View {
        ExpenseDetailLoadingView(
            expenseID: expenseID,
            repositories: repositories,
            deletion: deletion
        )
    }
}

#if DEBUG
private let spokenDinner: ExpenseDraft = ExpenseDraft(
    title: "Dinner",
    amount: 42.50,
    currencyCode: "USD",
    place: "Sakura Sushi",
    date: .now,
    source: .voice,
    spokenText: "Spent forty-two fifty on dinner at Sakura Sushi"
)

private let typedDinner: ExpenseDraft = ExpenseDraft(
    title: "Dinner",
    amount: 42.50,
    currencyCode: "USD",
    place: "Sakura Sushi",
    date: .now
)

// Saves the expense first, because the screen gets it from the store.
private struct ExpenseDetailPreviewView: View {
    @Environment(Repositories.self) private var repositories
    @State private var expenseID: Expense.ID?
    let draft: ExpenseDraft

    var body: some View {
        NavigationStack {
            if let expenseID {
                ExpenseDetailView(expenseID: expenseID)
            }
        }
        .task {
            do {
                expenseID = try await repositories.expenses.save(draft).id
            } catch {
                assertionFailure("Couldn't save the preview expense: \(error)")
            }
        }
    }
}

#Preview("Added by voice") {
    PreviewStoreView {
        ExpenseDetailPreviewView(draft: spokenDinner)
    }
}

#Preview("Typed, dark") {
    PreviewStoreView {
        ExpenseDetailPreviewView(draft: typedDinner)
    }
    .preferredColorScheme(.dark)
}
#endif
