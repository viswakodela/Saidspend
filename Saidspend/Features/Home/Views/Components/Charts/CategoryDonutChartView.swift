import Charts
import MobileDesignSystem
import SaidspendPreviews
import SaidspendShared
import SwiftUI

struct CategoryDonutChartView: View {
    let viewModel: HomeViewModel

    private var slices: [CategorySlices.Slice] {
        viewModel.categorySlices.slices
    }

    var body: some View {
        Group {
            if viewModel.hasLoaded && !viewModel.hasAnyExpenses {
                NoExpensesYetMessageView()
            } else {
                HStack(spacing: 16) {
                    ZStack {
                        donut
                        centerLabel
                    }
                    .frame(width: 136, height: 136)
                    legend
                }
            }
        }
        .frame(maxWidth: .infinity, minHeight: 150)
    }

    // MARK: - Pieces

    private var donut: some View {
        Chart {
            if slices.isEmpty {
                SectorMark(
                    angle: .value(String(localized: .homeChartAxisSpent), 1),
                    innerRadius: .ratio(0.65)
                )
                .foregroundStyle(.chartChip)
            }
            ForEach(Array(slices.enumerated()), id: \.element.id) { rank, slice in
                SectorMark(
                    angle: .value(String(localized: .homeChartAxisSpent), slice.amountSpent.doubleValue),
                    innerRadius: .ratio(0.65),
                    angularInset: 1.5
                )
                .foregroundStyle(color(forRank: rank))
                .accessibilityLabel(slice.categoryName)
                .accessibilityValue(slice.amountSpent.currency(viewModel.currencyCode))
            }
        }
        .chartLegend(.hidden)
    }

    private var centerLabel: some View {
        VStack(spacing: 2) {
            Text(chosenWeekMonthOrYearName)
                .textStyle(.caption2(color: .chartSecondaryLabel, lineLimit: 1))
            Text(viewModel.categorySlices.totalSpent.wholeCurrency(viewModel.currencyCode))
                .textStyle(.title2(color: .chartLabel, lineLimit: 1))
                .minimumScaleFactor(0.5)
        }
        .padding(.horizontal, 28)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var legend: some View {
        if slices.isEmpty {
            Text(.homeChartDonutEmpty)
                .textStyle(.caption1(color: .chartSecondaryLabel))
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            VStack(spacing: 6) {
                ForEach(Array(slices.enumerated()), id: \.element.id) { rank, slice in
                    LegendItem(
                        color: color(forRank: rank),
                        title: slice.categoryName,
                        value: slice.shareOfTotalSpent.formatted(.percent.precision(.fractionLength(0)))
                    )
                }
            }
        }
    }

    // "Week", "Nov" or "2026", inside the ring above the total.
    private var chosenWeekMonthOrYearName: String {
        let now: Date = viewModel.dateRanges.now
        switch viewModel.range {
        case .week:
            return String(localized: .homeChartRangeWeek)
        case .month:
            return now.formatted(.dateTime.month(.abbreviated))
        case .year:
            return now.formatted(.dateTime.year())
        }
    }

    private func color(forRank rank: Int) -> Color {
        let palette: [Color] = Color.chartPalette
        return palette[min(rank, palette.count - 1)]
    }
}

#if DEBUG
#Preview {
    PreviewStoreView {
        HomeViewModelPreviewView(chartType: .donut) { viewModel in
            CategoryDonutChartView(viewModel: viewModel)
                .padding()
                .background(Color.inverseBackground)
                .environment(\.colorScheme, .dark)
        }
    }
}

#Preview("Year") {
    PreviewStoreView {
        HomeViewModelPreviewView(range: .year, chartType: .donut) { viewModel in
            CategoryDonutChartView(viewModel: viewModel)
                .padding()
                .background(Color.inverseBackground)
                .environment(\.colorScheme, .dark)
        }
    }
}
#endif
