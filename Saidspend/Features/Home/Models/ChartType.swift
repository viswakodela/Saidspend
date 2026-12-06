import Foundation

/// Which type of chart Home's chart card shows. Home remembers the last one picked.
enum ChartType: String, CaseIterable, Identifiable {
    /// Spending per day, or per month in the Year view.
    case bars
    /// Spending by category.
    case donut
    /// How spending adds up over the period, next to the last one.
    case trend

    var id: Self {
        self
    }

    var name: String {
        switch self {
        case .bars:
            String(localized: .homeChartTypeBars)
        case .donut:
            String(localized: .homeChartTypeDonut)
        case .trend:
            String(localized: .homeChartTypeTrend)
        }
    }

    var systemImage: String {
        switch self {
        case .bars:
            "chart.bar.fill"
        case .donut:
            "chart.pie.fill"
        case .trend:
            "chart.line.uptrend.xyaxis"
        }
    }
}
