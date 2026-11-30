import MobileDesignSystem
import SaidspendRepository
import SwiftUI

struct TodayExpensesSectionView: View {
    let viewModel: HomeViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(.homeTodayTitle)
                    .textCase(.uppercase)
                    .textStyle(.footnote())
                    .textDesign(.brand)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text(summary)
                    .textStyle(.caption2(color: .secondaryLabel, lineLimit: 1))
            }
            if viewModel.todayExpenses.isEmpty {
                if viewModel.hasLoaded {
                    Text(.homeTodayEmpty)
                        .textStyle(.callout(color: .secondaryLabel))
                        .padding(.vertical, 10)
                }
            } else {
                VStack(spacing: 0) {
                    ForEach(viewModel.todayExpenses) { expense in
                        ExpenseRowView(expense: expense)
                    }
                }
            }
        }
    }

    private var summary: String {
        let count = String(localized: .homeTodayCount(viewModel.todayExpenses.count))
        let total = viewModel.todayTotal.currency(viewModel.currencyCode)
        return String(localized: .homeTodaySummary(count, total))
    }
}

#Preview {
    PreviewStoreView {
        HomeViewModelPreviewView { viewModel in
            TodayExpensesSectionView(viewModel: viewModel)
                .padding()
        }
    }
}
