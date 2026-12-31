import MobileDesignSystem
import SaidspendRepository
import SaidspendShared
import SwiftUI

// An expense shown as the design system's standard RowItem. An upcoming one shows
// its date in place of the place, and a grey amount because it isn't spent yet.
// `isInGroupedList` switches to the plain iOS look for white cards in a grouped list.
// Tapping it calls `action`.
public struct ExpenseRowView: View {
    private let expense: Expense
    private let isUpcoming: Bool
    private let dateRanges: DateRanges
    private let isInGroupedList: Bool
    private let action: () -> Void

    /// `dateRanges` tells whether an upcoming date is in another year, and so shows its year.
    public init(
        expense: Expense,
        isUpcoming: Bool = false,
        dateRanges: DateRanges = DateRanges(),
        isInGroupedList: Bool = false,
        action: @escaping () -> Void
    ) {
        self.expense = expense
        self.isUpcoming = isUpcoming
        self.dateRanges = dateRanges
        self.isInGroupedList = isInGroupedList
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            RowItem(style: style)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    // Marks an expense that repeats.
    private var repeatMark: RowItem.TitleSymbol? {
        guard expense.repeatingExpenseID != nil else {
            return nil
        }
        return RowItem.TitleSymbol(systemName: "repeat", accessibilityLabel: String(localized: .expenseRepeats))
    }

    private var style: RowItem.Style {
        let amount: String = String(localized: CommonStrings.expenseAmountSpent(expense.amount.currency(expense.currencyCode)))
        let amountColor: Color? = isUpcoming ? Color.secondaryLabel : nil
        if isInGroupedList {
            return .grouped(
                systemName: expense.category.symbolName,
                title: expense.displayName,
                titleSymbol: repeatMark,
                subtitle: details,
                value: amount,
                valueColor: amountColor
            )
        }
        return .standard(
            systemName: expense.category.symbolName,
            title: expense.displayName,
            titleSymbol: repeatMark,
            subtitle: details,
            value: amount,
            valueColor: amountColor
        )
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
                category: category,
                repeatingExpenseID: UUID()
            ),
            isUpcoming: true
        ) {}
    }
    .padding()
}
#endif
