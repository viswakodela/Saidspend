import MobileDesignSystem
import SaidspendRepository
import SwiftUI

// An expense shown as the design system's standard RowItem.
struct ExpenseRowView: View {
    let expense: Expense

    var body: some View {
        RowItem(
            style: .standard(
                systemName: expense.category.symbolName,
                title: expense.title.isEmpty ? expense.category.name : expense.title,
                subtitle: details,
                value: String(localized: .expenseAmountSpent(expense.amount.currency(expense.currencyCode)))
            )
        )
    }

    private var details: String {
        expense.place.isEmpty
            ? expense.category.name
            : String(localized: .expenseDetails(expense.place, expense.category.name))
    }
}

#if DEBUG
#Preview {
    let category: ExpenseCategory = ExpenseCategory(
        name: BuiltInCategory.foodAndDining.name,
        symbolName: BuiltInCategory.foodAndDining.symbolName,
        sortOrder: 0,
        builtIn: .foodAndDining
    )
    VStack(spacing: 0) {
        ExpenseRowView(
            expense: Expense(
                title: "Coffee & croissant",
                amount: 9.40,
                currencyCode: "USD",
                place: "Corner Café",
                date: .now,
                category: category
            )
        )
        ExpenseRowView(
            expense: Expense(
                title: "",
                amount: 14,
                currencyCode: "USD",
                date: .now,
                category: category
            )
        )
    }
    .padding()
}
#endif
