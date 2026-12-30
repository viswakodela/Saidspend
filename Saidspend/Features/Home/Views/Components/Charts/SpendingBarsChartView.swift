import Charts
import MobileDesignSystem
import SaidspendPreviews
import SaidspendShared
import SwiftUI

struct SpendingBarsChartView: View {
    let viewModel: HomeViewModel

    private var range: ChartRange {
        viewModel.range
    }

    var body: some View {
        VStack(spacing: 8) {
            bars
            axisLabels
        }
    }

    // MARK: - Pieces

    private var bars: some View {
        let maxTotal: Double = max(viewModel.bars.map(\.amountSpent.doubleValue).max() ?? 0, 1)
        let sliver: Double = maxTotal * 0.035
        return Chart(viewModel.bars) { bar in
            BarMark(
                x: .value(String(localized: .homeChartAxisDate), bar.dayOrMonth, unit: range.barUnit),
                y: .value(String(localized: .homeChartAxisSpent), max(bar.amountSpent.doubleValue, sliver))
            )
            .foregroundStyle(style(for: bar))
            .clipShape(.rect(cornerRadius: 3))
            .accessibilityLabel(bar.dayOrMonth.formatted(barDateFormat))
            .accessibilityValue(bar.amountSpent.currency(viewModel.currencyCode))
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartYScale(domain: 0...maxTotal)
        .frame(height: 116)
        .padding(.top, 12)
        .overlay(alignment: .topTrailing) {
            if hasSpending {
                currentTag
            }
        }
        .overlay {
            if viewModel.hasLoaded && !viewModel.hasAnyExpenses {
                NoExpensesYetMessageView()
            }
        }
    }

    private var hasSpending: Bool {
        viewModel.bars.contains { $0.amountSpent > 0 }
    }

    private var currentTag: some View {
        let label: String = range == .year
            ? viewModel.dateRanges.now.formatted(.dateTime.month(.abbreviated))
            : String(localized: .homeChartTagToday)
        return AccentTag(String(localized: .homeChartTag(label, viewModel.currentBarTotal.currency(viewModel.currencyCode))))
            .offset(y: -2)
    }

    private var axisLabels: some View {
        HStack {
            if let first = viewModel.bars.first {
                Text(first.dayOrMonth.formatted(barDateFormat))
            }
            Spacer()
            Text(range == .year ? .homeChartMonthlySpend : .homeChartDailySpend)
            Spacer()
            if let last = viewModel.bars.last {
                Text(last.dayOrMonth.formatted(barDateFormat))
            }
        }
        .textStyle(.caption2(color: .chartSecondaryLabel, lineLimit: 1))
    }

    private var barDateFormat: Date.FormatStyle {
        range == .year
            ? .dateTime.month(.abbreviated)
            : .dateTime.month(.abbreviated).day()
    }

    private func style(for bar: BarChartData.Bar) -> AnyShapeStyle {
        if bar.isTodayOrThisMonth {
            return AnyShapeStyle(.accentGradient)
        }
        if bar.isStillToCome || bar.amountSpent == 0 {
            return AnyShapeStyle(.chartChip)
        }
        return AnyShapeStyle(.chartBar)
    }
}

#if DEBUG
#Preview {
    PreviewStoreView {
        HomeViewModelPreviewView { viewModel in
            SpendingBarsChartView(viewModel: viewModel)
                .padding()
                .background(Color.inverseBackground)
                .environment(\.colorScheme, .dark)
        }
    }
}

#Preview("Year") {
    PreviewStoreView {
        HomeViewModelPreviewView(range: .year) { viewModel in
            SpendingBarsChartView(viewModel: viewModel)
                .padding()
                .background(Color.inverseBackground)
                .environment(\.colorScheme, .dark)
        }
    }
}
#endif
