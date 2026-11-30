import Foundation

enum ChartRange: String, CaseIterable, Identifiable {
    case week
    case month
    case year

    var id: Self {
        self
    }

    var shortName: String {
        switch self {
        case .week: String(localized: .homeChartRangeWeekShort)
        case .month: String(localized: .homeChartRangeMonthShort)
        case .year: String(localized: .homeChartRangeYearShort)
        }
    }

    var name: String {
        switch self {
        case .week: String(localized: .homeChartRangeWeek)
        case .month: String(localized: .homeChartRangeMonth)
        case .year: String(localized: .homeChartRangeYear)
        }
    }

    // Each bar covers one day, except in the year chart where it covers a month.
    var barUnit: Calendar.Component {
        switch self {
        case .week, .month: .day
        case .year: .month
        }
    }

    var period: Calendar.Component {
        switch self {
        case .week: .weekOfYear
        case .month: .month
        case .year: .year
        }
    }
}
