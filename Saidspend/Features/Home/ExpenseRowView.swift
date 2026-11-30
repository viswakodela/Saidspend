import MobileDesignSystem
import SaidspendRepository
import SwiftUI

struct ExpenseRowView: View {
    let expense: Expense

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: expense.category.symbolName)
                .textStyle(.subheadline())
                .frame(width: 38, height: 38)
                .background(.tertiarySystemBackground, in: .rect(cornerRadius: 11))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(expense.title.isEmpty ? expense.category.name : expense.title)
                    .textCase(.uppercase)
                    .textStyle(.subheadline(lineLimit: 1))
                Text(details)
                    .textStyle(.caption2(color: .secondaryLabel, lineLimit: 1))
            }
            Spacer(minLength: 8)
            Text(.expenseAmountSpent(expense.amount.currency(expense.currencyCode)))
                .textStyle(.subheadline(lineLimit: 1))
                .textDesign(.brand)
                .monospacedDigit()
        }
        .padding(.vertical, 10)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(.opaqueSeparator)
                .frame(height: 1)
        }
        .accessibilityElement(children: .combine)
    }

    private var details: String {
        expense.place.isEmpty
            ? expense.category.name
            : String(localized: .expenseDetails(expense.place, expense.category.name))
    }
}

#Preview {
    PreviewStoreView {
        HomeViewModelPreviewView { viewModel in
            VStack(spacing: 0) {
                ForEach(viewModel.todayExpenses) { expense in
                    ExpenseRowView(expense: expense)
                }
            }
            .padding()
        }
    }
}
