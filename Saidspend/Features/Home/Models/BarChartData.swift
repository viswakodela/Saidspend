import Foundation
import SaidspendRepository
import SaidspendShared

enum BarChartData {
    /// One bar on Home's bar chart. In the Week and Month views a bar is one day;
    /// in the Year view it's one month.
    struct Bar: Identifiable, Hashable {
        /// The start of the day (or month) this bar covers, such as November 12 at midnight.
        /// Used to place the bar on the chart and to label it.
        let dayOrMonth: Date

        /// How much was spent on that day or in that month, in the device's currency.
        /// Zero when nothing was spent; the chart still draws a thin grey bar.
        let amountSpent: Decimal

        /// True for today's bar, or this month's bar in the Year view.
        /// The chart draws it in the accent gradient and shows its amount in a tag above it.
        let isTodayOrThisMonth: Bool

        /// True for days (or months) that haven't happened yet, such as November 29
        /// and 30 when today is the 28th. The chart draws them as empty grey bars.
        let isStillToCome: Bool

        var id: Date {
            dayOrMonth
        }
    }

    /// One bar for every day of the chosen week or month, or every month of the chosen year:
    /// 7, 28 to 31, or 12 bars. Days or months with no spending get a zero bar, so the chart
    /// always shows the whole week, month or year.
    static func bars(
        for range: ChartRange,
        dateRanges: DateRanges,
        dailyTotals: [DailyTotal]
    ) -> [Bar] {
        let calendar: Calendar = dateRanges.calendar
        let chosenRange: DateInterval = dateRanges.thisWeekMonthOrYear(for: range)
        let oneBarCovers: Calendar.Component = range.barUnit

        var bars: [Bar] = []
        var dayOrMonth: Date = chosenRange.start
        while dayOrMonth < chosenRange.end {
            let barDayOrMonth: Date = dayOrMonth
            let amountSpent: Decimal = dailyTotals
                .filter { calendar.isDate($0.day, equalTo: barDayOrMonth, toGranularity: oneBarCovers) }
                .reduce(Decimal.zero) { $0 + $1.total }
            let isTodayOrThisMonth: Bool = calendar.isDate(dateRanges.now, equalTo: barDayOrMonth, toGranularity: oneBarCovers)
            bars.append(
                Bar(
                    dayOrMonth: barDayOrMonth,
                    amountSpent: amountSpent,
                    isTodayOrThisMonth: isTodayOrThisMonth,
                    isStillToCome: !isTodayOrThisMonth && barDayOrMonth > dateRanges.now
                )
            )
            guard let nextDayOrMonth = calendar.date(byAdding: oneBarCovers, value: 1, to: dayOrMonth) else {
                break
            }
            dayOrMonth = nextDayOrMonth
        }
        return bars
    }
}
