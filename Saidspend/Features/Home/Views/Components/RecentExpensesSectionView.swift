import MobileDesignSystem
import SaidspendRepository
import SwiftUI

struct RecentExpensesSectionView: View {
    let viewModel: HomeViewModel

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
                        RecentDayHeaderView(
                            label: label(for: day.date),
                            total: amount(day.total, others: day.otherCurrencies)
                        )
                        ForEach(day.expenses) { expense in
                            ExpenseRowView(expense: expense)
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
        return String(localized: .homeRecentSummary(count, amount(recent.total, others: recent.otherCurrencies)))
    }

    private var emptyCard: some View {
        CardBase(style: .dashed, cornerRadius: 18) {
            VStack(alignment: .leading, spacing: 6) {
                Text(.homeRecentEmptyTitle(viewModel.dateRanges.now.formatted(.dateTime.month(.wide))))
                    .textCase(.uppercase)
                    .textStyle(.subheadline())
                    .textDesign(.brand)
                Text(.homeRecentEmptyMessage)
                    .textStyle(.callout(color: .secondaryLabel))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
        }
        .padding(.top, 8)
    }

    private func label(for date: Date) -> String {
        let dateRanges: DateRanges = viewModel.dateRanges
        let calendar: Calendar = dateRanges.calendar
        if calendar.isDate(date, inSameDayAs: dateRanges.now) {
            return String(localized: .homeRecentDayToday)
        }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: dateRanges.now),
           calendar.isDate(date, inSameDayAs: yesterday) {
            return String(localized: .homeRecentDayYesterday)
        }
        return date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
    }

    private func amount(
        _ total: Decimal,
        others: [String: Decimal]
    ) -> String {
        others.keys.sorted().reduce(total.currency(viewModel.currencyCode)) { text, code in
            String(localized: .homeAmountWithOther(text, (others[code] ?? 0).currency(code)))
        }
    }
}

#if DEBUG
#Preview {
    PreviewStoreView {
        HomeViewModelPreviewView { viewModel in
            RecentExpensesSectionView(viewModel: viewModel)
                .padding()
        }
    }
}

#Preview("Empty") {
    PreviewStoreView(sampleData: false) {
        HomeViewModelPreviewView { viewModel in
            RecentExpensesSectionView(viewModel: viewModel)
                .padding()
        }
    }
}
#endif
