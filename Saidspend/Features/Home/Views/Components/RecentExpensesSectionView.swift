import MobileDesignSystem
import SaidspendPreviews
import SaidspendRepository
import SaidspendShared
import SaidspendSharedUI
import SwiftUI

// The heading, the day headings and the rows go straight into Home's LazyVStack, so it creates
// each one only when needed. That's why the space above the heading is set here: a modifier on
// this view would apply to every row.
struct RecentExpensesSectionView: View {
    let viewModel: HomeViewModel
    let onUserDidTapExpense: (Expense) -> Void

    private var recent: RecentExpenses {
        viewModel.recent
    }

    var body: some View {
        SectionHeader(
            title: title,
            detail: summary
        )
        .padding(.top, 18)
        .padding(.bottom, 6)
        if recent.isEmpty {
            if viewModel.hasLoaded {
                emptyCard
            }
        } else {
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
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    RecentExpensesSectionView(viewModel: viewModel) { _ in }
                }
                .padding()
            }
        }
    }
}

#Preview("Empty") {
    PreviewStoreView(sampleData: false) {
        HomeViewModelPreviewView { viewModel in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    RecentExpensesSectionView(viewModel: viewModel) { _ in }
                }
                .padding()
            }
        }
    }
}
#endif
