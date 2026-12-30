import Foundation
import SaidspendShared

extension DateRanges {
    /// This week, this month or this year, matching the W / M / Y picked on the Home chart.
    /// Use it to ask the store for the expenses the chart should show.
    ///
    /// On Saturday, November 28:
    /// - `.week` gives Monday, November 23 to Sunday, November 29 (when weeks start on Monday)
    /// - `.month` gives November 1 to November 30
    /// - `.year` gives January 1 to December 31
    func thisWeekMonthOrYear(for chartRange: ChartRange) -> DateInterval {
        interval(of: chartRange.period)
    }

    /// The whole week, month or year before `thisWeekMonthOrYear(for:)`.
    /// The trend chart compares this period with it.
    ///
    /// On Saturday, November 28:
    /// - `.week` gives Monday, November 16 to Sunday, November 22
    /// - `.month` gives October 1 to October 31
    /// - `.year` gives January 1 to December 31, 2025
    func lastWeekMonthOrYear(for chartRange: ChartRange) -> DateInterval {
        let sameDayLastTime: Date = calendar.date(byAdding: chartRange.period, value: -1, to: now) ?? now
        let lastTime: DateRanges = DateRanges(now: sameDayLastTime, calendar: calendar)
        return lastTime.thisWeekMonthOrYear(for: chartRange)
    }
}
