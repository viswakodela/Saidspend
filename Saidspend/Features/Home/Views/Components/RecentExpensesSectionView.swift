import MobileDesignSystem
import SaidspendRepository
import SwiftUI

struct RecentExpensesSectionView: View {
    let viewModel: HomeViewModel
    let onUserDidTapExpense: (Expense) -> Void

    private var recent: RecentExpenses {
        viewModel.recent
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionHeader(
                title: title,
                detail: summary
            )
            if recent.isEmpty {
                if viewModel.hasLoaded {
                    emptyCard
                }
            } else {
                VStack(spacing: 0) {
                    ForEach(recent.days) { day in
                        SubsectionHeader(
                            title: day.title(dateRanges: viewModel.dateRanges),
                            detail: day.total.currency(viewModel.currencyCode, others: day.otherCurrencies)
                        )
                        ForEach(day.expenses) { expense in
                            ExpenseRowView(expense: expense) {
                                onUserDidTapExpense(expense)
                            }
                            .swipeToDelete(expense, with: viewModel.deletion)
                        }
                    }
                }
            }
        }
    }

    private var title: String {
        switch recent.scope {
        case .today: String(localized: .homeRecentTitleToday)
        case .week: String(localized: .homeRecentTitleWeek)
        case .month: String(localized: .homeRecentTitleMonth)
        }
    }

    private var summary: String {
        let count: String = String(localized: .homeRecentCount(recent.count))
        if recent.isEmpty {
            return count
        }
        return String(localized: .homeRecentSummary(count, recent.total.currency(viewModel.currencyCode, others: recent.otherCurrencies)))
    }

    private var emptyCard: some View {
        EmptyMessageCard(
            title: String(localized: .homeRecentEmptyTitle(viewModel.dateRanges.now.formatted(.dateTime.month(.wide)))),
            message: String(localized: .homeRecentEmptyMessage)
        )
        .padding(.top, 8)
    }
}

#if DEBUG
#Preview {
    PreviewStoreView {
        HomeViewModelPreviewView { viewModel in
            RecentExpensesSectionView(viewModel: viewModel) { _ in }
                .padding()
        }
    }
}

#Preview("Empty") {
    PreviewStoreView(sampleData: false) {
        HomeViewModelPreviewView { viewModel in
            RecentExpensesSectionView(viewModel: viewModel) { _ in }
                .padding()
        }
    }
}
#endif
