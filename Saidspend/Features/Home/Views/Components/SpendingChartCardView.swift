import Charts
import MobileDesignSystem
import SwiftUI

// The dark chart card. Only the daily bars chart exists so far; the donut and
// trend charts, and the switcher between them, come next.
struct SpendingChartCardView: View {
    let viewModel: HomeViewModel

    private var range: ChartRange {
        viewModel.range
    }

    var body: some View {
        CardBase(style: .inverse, cornerRadius: 22) {
            content
                .padding(.vertical, 12)
                .padding(.horizontal, 14)
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Spacer()
                Picker(String(localized: .homeChartRange), selection: rangeSelection) {
                    ForEach(ChartRange.allCases) { range in
                        Text(range.shortName)
                            .accessibilityLabel(range.name)
                            .tag(range)
                    }
                }
                .pickerStyle(.segmented)
                .fixedSize()
            }
            VStack(spacing: 8) {
                bars
                axisLabels
            }
        }
    }

    private var bars: some View {
        let maxTotal: Double = max(viewModel.bars.map(\.total.doubleValue).max() ?? 0, 1)
        let sliver: Double = maxTotal * 0.035
        return Chart(viewModel.bars) { bar in
            BarMark(
                x: .value(String(localized: .homeChartAxisDate), bar.start, unit: range.barUnit),
                y: .value(String(localized: .homeChartAxisSpent), max(bar.total.doubleValue, sliver))
            )
            .foregroundStyle(style(for: bar))
            .clipShape(.rect(cornerRadius: 3))
            .accessibilityLabel(bar.start.formatted(barDateFormat))
            .accessibilityValue(bar.total.currency(viewModel.currencyCode))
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
                emptyMessage
            }
        }
    }

    private var hasSpending: Bool {
        viewModel.bars.contains { $0.total > 0 }
    }

    private var currentTag: some View {
        let label: String = range == .year
            ? viewModel.periods.now.formatted(.dateTime.month(.abbreviated))
            : String(localized: .homeChartTagToday)
        return AccentTag(String(localized: .homeChartTag(label, viewModel.currentBarTotal.currency(viewModel.currencyCode))))
            .offset(y: -2)
    }

    private var emptyMessage: some View {
        VStack(spacing: 4) {
            Text(.homeChartEmptyTitle)
                .textStyle(.subheadline(color: .chartLabel))
            Text(.homeChartEmptyMessage)
                .textStyle(.caption1(color: .chartSecondaryLabel))
        }
        .multilineTextAlignment(.center)
    }

    private var axisLabels: some View {
        HStack {
            if let first = viewModel.bars.first {
                Text(first.start.formatted(barDateFormat))
            }
            Spacer()
            Text(range == .year ? .homeChartMonthlySpend : .homeChartDailySpend)
            Spacer()
            if let last = viewModel.bars.last {
                Text(last.start.formatted(barDateFormat))
            }
        }
        .textStyle(.caption2(color: .chartSecondaryLabel, lineLimit: 1))
    }

    private var barDateFormat: Date.FormatStyle {
        range == .year
            ? .dateTime.month(.abbreviated)
            : .dateTime.month(.abbreviated).day()
    }

    private var rangeSelection: Binding<ChartRange> {
        Binding(
            get: { viewModel.range },
            set: { viewModel.onUserDidSelectRange($0) }
        )
    }

    private func style(for bar: SpendingBar) -> AnyShapeStyle {
        if bar.isCurrent {
            return AnyShapeStyle(.accentGradient)
        }
        if bar.isFuture || bar.total == 0 {
            return AnyShapeStyle(.chartChip)
        }
        return AnyShapeStyle(.chartBar)
    }
}

#Preview {
    PreviewStoreView {
        HomeViewModelPreviewView { viewModel in
            SpendingChartCardView(viewModel: viewModel)
                .padding()
        }
    }
}

#Preview("Year") {
    PreviewStoreView {
        HomeViewModelPreviewView(range: .year) { viewModel in
            SpendingChartCardView(viewModel: viewModel)
                .padding()
        }
    }
}
