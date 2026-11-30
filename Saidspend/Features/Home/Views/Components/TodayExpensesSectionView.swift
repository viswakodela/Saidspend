import MobileDesignSystem
import SaidspendRepository
import SwiftUI

struct TodayExpensesSectionView: View {
    let viewModel: HomeViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionHeader(
                title: String(localized: .homeTodayTitle),
                detail: summary
            )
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
