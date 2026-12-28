import MobileDesignSystem
import SaidspendRepository
import SwiftUI

// An expense shown as the design system's standard RowItem. An upcoming one shows
// its date in place of the place, and a grey amount because it isn't spent yet.
// `isInGroupedList` switches to the plain iOS look for white cards in a grouped list.
// Tapping it calls `action`.
struct ExpenseRowView: View {
    let expense: Expense
    var isUpcoming: Bool = false
    /// Tells whether an upcoming date is in another year, and so shows its year.
    var dateRanges: DateRanges = DateRanges()
    var isInGroupedList: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            RowItem(style: style)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private var style: RowItem.Style {
        let amount: String = String(localized: .expenseAmountSpent(expense.amount.currency(expense.currencyCode)))
        let amountColor: Color? = isUpcoming ? Color.secondaryLabel : nil
        if isInGroupedList {
            return .grouped(
                systemName: expense.category.symbolName,
                title: title,
                subtitle: details,
                value: amount,
                valueColor: amountColor
            )
        }
        return .standard(
            systemName: expense.category.symbolName,
            title: title,
            subtitle: details,
            value: amount,
            valueColor: amountColor
        )
    }

    // What, then Where, then the category, so an expense saved without a
    // name still reads as something specific.
    private var title: String {
        if !expense.title.isEmpty {
            return expense.title
        }
        if !expense.place.isEmpty {
            return expense.place
        }
        return expense.category.name
    }

    private var details: String {
        if isUpcoming {
            let date: String = dateRanges.shortText(for: expense.date)
            return String(localized: .expenseUpcomingDetails(date, expense.category.name))
        }
        return expense.place.isEmpty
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
        ) {}
        ExpenseRowView(
            expense: Expense(
                title: "",
                amount: 14,
                currencyCode: "USD",
                date: .now,
                category: category
            )
        ) {}
        ExpenseRowView(
            expense: Expense(
                title: "Rent",
                amount: 1200,
                currencyCode: "USD",
                date: .now,
                category: category
            ),
            isUpcoming: true
        ) {}
    }
    .padding()
}
#endif
