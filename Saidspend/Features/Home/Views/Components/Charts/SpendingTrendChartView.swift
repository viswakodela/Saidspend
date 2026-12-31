import Charts
import MobileDesignSystem
import SaidspendPreviews
import SaidspendShared
import SwiftUI

// How spending adds up over this week, month or year (solid line, up to today),
// next to the whole of the last one (dashed line).
struct SpendingTrendChartView: View {
    let viewModel: HomeViewModel

    private var range: ChartRange {
        viewModel.range
    }

    private var trend: SpendingTrend {
        viewModel.trend
    }

    var body: some View {
        VStack(spacing: 8) {
            lines
            ChartAxisLabels(
                leading: firstDayOrMonth.formatted(axisDateFormat),
                center: thisVersusLastLabel,
                trailing: lastDayOrMonth.formatted(axisDateFormat)
            )
        }
    }

    // MARK: - Pieces

    private var lines: some View {
        Chart {
            ForEach(trend.lastWeekMonthOrYear) { point in
                LineMark(
                    x: .value(String(localized: .homeChartAxisDate), point.dayOrMonthIndex),
                    y: .value(String(localized: .homeChartAxisSpent), point.runningTotal.doubleValue),
                    series: .value(String(localized: .homeChartTrendSeries), String(localized: .homeChartTrendLastPeriod))
                )
                .foregroundStyle(.chartSecondaryLabel)
                .lineStyle(StrokeStyle(lineWidth: 2, dash: [4, 4]))
            }
            ForEach(trend.thisWeekMonthOrYearSoFar) { point in
                AreaMark(
                    x: .value(String(localized: .homeChartAxisDate), point.dayOrMonthIndex),
                    y: .value(String(localized: .homeChartAxisSpent), point.runningTotal.doubleValue)
                )
                .foregroundStyle(Color.tintColor.opacity(0.16))
                LineMark(
                    x: .value(String(localized: .homeChartAxisDate), point.dayOrMonthIndex),
                    y: .value(String(localized: .homeChartAxisSpent), point.runningTotal.doubleValue),
                    series: .value(String(localized: .homeChartTrendSeries), String(localized: .homeChartTrendThisPeriod))
                )
                .foregroundStyle(.tintColor)
                .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
            }
            if let today = trend.thisWeekMonthOrYearSoFar.last {
                PointMark(
                    x: .value(String(localized: .homeChartAxisDate), today.dayOrMonthIndex),
                    y: .value(String(localized: .homeChartAxisSpent), today.runningTotal.doubleValue)
                )
                .foregroundStyle(.tintColor)
                .symbolSize(80)
            }
        }
        .chartXScale(domain: 0...max(trend.numberOfDaysOrMonths - 1, 1))
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 3)) { _ in
                AxisGridLine()
                    .foregroundStyle(.chartChip)
            }
        }
        .frame(height: 128)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(thisVersusLastLabel)
        .accessibilityValue((trend.thisWeekMonthOrYearSoFar.last?.runningTotal ?? 0).currency(viewModel.currencyCode))
        .overlay {
            if viewModel.hasLoaded && !viewModel.hasAnyExpenses {
                NoExpensesYetMessageView()
            }
        }
    }

    private var firstDayOrMonth: Date {
        viewModel.dateRanges.thisWeekMonthOrYear(for: range).start
    }

    private var lastDayOrMonth: Date {
        let end: Date = viewModel.dateRanges.thisWeekMonthOrYear(for: range).end
        return viewModel.dateRanges.calendar.date(byAdding: range.barUnit, value: -1, to: end) ?? end
    }

    private var axisDateFormat: Date.FormatStyle {
        range == .year
            ? .dateTime.month(.abbreviated)
            : .dateTime.month(.abbreviated).day()
    }

    // "This week vs last (dashed)", "Nov vs Oct (dashed)" or "2026 vs 2025 (dashed)".
    private var thisVersusLastLabel: String {
        let thisTime: Date = viewModel.dateRanges.now
        let lastTime: Date = viewModel.dateRanges.lastWeekMonthOrYear(for: range).start
        switch range {
        case .week:
            return String(localized: .homeChartTrendWeek)
        case .month:
            let format: Date.FormatStyle = .dateTime.month(.abbreviated)
            return String(localized: .homeChartTrendCompare(thisTime.formatted(format), lastTime.formatted(format)))
        case .year:
            let format: Date.FormatStyle = .dateTime.year()
            return String(localized: .homeChartTrendCompare(thisTime.formatted(format), lastTime.formatted(format)))
        }
    }
}

#if DEBUG
#Preview {
    PreviewStoreView {
        HomeViewModelPreviewView(chartType: .trend) { viewModel in
            SpendingTrendChartView(viewModel: viewModel)
                .padding()
                .background(Color.inverseBackground)
                .environment(\.colorScheme, .dark)
        }
    }
}

#Preview("Year") {
    PreviewStoreView {
        HomeViewModelPreviewView(range: .year, chartType: .trend) { viewModel in
            SpendingTrendChartView(viewModel: viewModel)
                .padding()
                .background(Color.inverseBackground)
                .environment(\.colorScheme, .dark)
        }
    }
}
#endif
