import MobileDesignSystem
import SaidspendPreviews
import SaidspendRepository
import SaidspendShared
import SaidspendSharedUI
import SwiftUI

struct UpcomingExpensesSectionView: View {
    let viewModel: HomeViewModel
    let onUserDidTapExpense: (Expense) -> Void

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
                    ) {
                        onUserDidTapExpense(expense)
                    }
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
            UpcomingExpensesSectionView(viewModel: viewModel) { _ in }
                .padding()
        }
    }
}

#Preview("Dark") {
    PreviewStoreView {
        HomeViewModelPreviewView { viewModel in
            UpcomingExpensesSectionView(viewModel: viewModel) { _ in }
                .padding()
        }
    }
    .preferredColorScheme(.dark)
}
#endif
