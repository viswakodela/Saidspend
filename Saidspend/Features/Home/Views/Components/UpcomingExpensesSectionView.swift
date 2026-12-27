import MobileDesignSystem
import SaidspendRepository
import SwiftUI

struct UpcomingExpensesSectionView: View {
    let viewModel: HomeViewModel

    private var upcoming: UpcomingExpenses {
        viewModel.upcoming
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionHeader(
                title: String(localized: .homeUpcomingTitle),
                detail: summary
            )
            VStack(spacing: 0) {
                ForEach(upcoming.expenses) { expense in
                    ExpenseRowView(
                        expense: expense,
                        isUpcoming: true,
                        dateRanges: viewModel.dateRanges
                    )
                    .swipeToDelete(expense, with: viewModel.deletion)
                }
            }
        }
    }

    private var summary: String {
        String(
            localized: .homeRecentSummary(
                String(localized: .homeRecentCount(upcoming.expenses.count)),
                upcoming.total.currency(viewModel.currencyCode, others: upcoming.otherCurrencies)
            )
        )
    }
}

#if DEBUG
#Preview {
    PreviewStoreView {
        HomeViewModelPreviewView { viewModel in
            UpcomingExpensesSectionView(viewModel: viewModel)
                .padding()
        }
    }
}

#Preview("Dark") {
    PreviewStoreView {
        HomeViewModelPreviewView { viewModel in
            UpcomingExpensesSectionView(viewModel: viewModel)
                .padding()
        }
    }
    .preferredColorScheme(.dark)
}
#endif
