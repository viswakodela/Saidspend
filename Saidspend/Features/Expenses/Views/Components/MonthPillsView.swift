import MobileDesignSystem
import SaidspendPreviews
import SaidspendShared
import SwiftUI

/// The row of months on All expenses: All, then every month back to the oldest
/// expense, newest first. It scrolls sideways.
struct MonthPillsView: View {
    let viewModel: AllExpensesViewModel

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                pill(
                    String(localized: .expensesMonthAll),
                    accessibilityLabel: String(localized: .expensesMonthAllTime),
                    choice: .all
                )
                ForEach(viewModel.months, id: \.self) { month in
                    pill(
                        title(for: month),
                        accessibilityLabel: month.formatted(.dateTime.month(.wide).year()),
                        choice: .month(month)
                    )
                }
            }
        }
        .scrollIndicators(.hidden)
        // Lets the pills run to the edges of the screen instead of stopping at the list's margins.
        .scrollClipDisabled()
    }

    // MARK: - Pieces

    private func pill(
        _ title: String,
        accessibilityLabel: String,
        choice: MonthChoice
    ) -> some View {
        Pill(
            title,
            accessibilityLabel: accessibilityLabel,
            isSelected: viewModel.selectedMonth == choice
        ) {
            Task {
                await viewModel.onUserDidSelectMonth(choice)
            }
        }
    }

    /// "Nov" for a month this year, "Nov 2025" for any other.
    private func title(for month: Date) -> String {
        guard viewModel.dateRanges.isThisYear(month) else {
            return month.formatted(.dateTime.month(.abbreviated).year())
        }
        return month.formatted(.dateTime.month(.abbreviated))
    }
}

#if DEBUG
#Preview {
    PreviewStoreView {
        NavigationStack {
            AllExpensesView()
        }
    }
}

#Preview("Dark") {
    PreviewStoreView {
        NavigationStack {
            AllExpensesView()
        }
    }
    .preferredColorScheme(.dark)
}
#endif
