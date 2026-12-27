import SaidspendRepository
import SwiftUI

struct ExpenseDetailView: View {
    @Environment(Repositories.self) private var repositories
    let expense: Expense

    var body: some View {
        ExpenseDetailContentView(repositories: repositories, expense: expense)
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

#Preview("Added by voice") {
    PreviewStoreView {
        NavigationStack {
            ExpenseDetailView(expense: spokenExpense)
        }
    }
}

#Preview("Typed, dark") {
    PreviewStoreView {
        NavigationStack {
            ExpenseDetailView(expense: typedExpense)
        }
    }
    .preferredColorScheme(.dark)
}
#endif
