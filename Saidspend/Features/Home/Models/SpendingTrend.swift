import Foundation
import SaidspendRepository
import SaidspendShared

/// The two lines of Home's trend chart: how spending adds up over this week, month
/// or year so far, next to how it added up over the whole of the last one.
///
/// Points are placed by day number (month number in the Year view), so on
/// November 28 this month's line has 28 points and October's has 31.
struct SpendingTrend: Hashable {
    /// One point on a line: everything spent from the start of the period up to that day or month.
    struct Point: Identifiable, Hashable {
        /// Which day of the period (or month of the year) this is, counted from 0.
        /// 0 is the 1st of the month, the first day of the week, or January.
        let dayOrMonthIndex: Int

        /// Everything spent from the start of the period up to and including this day or month.
        let runningTotal: Decimal

        var id: Int {
            dayOrMonthIndex
        }
    }

    /// This week, month or year, from its first day up to today.
    let thisWeekMonthOrYearSoFar: [Point]

    /// The whole of last week, month or year, from its first day to its last.
    let lastWeekMonthOrYear: [Point]

    /// How many days or months the chart's x-axis shows: the longer of the two periods.
    let numberOfDaysOrMonths: Int

    /// No lines, before Home has loaded.
    static let empty: SpendingTrend = SpendingTrend(
        thisWeekMonthOrYearSoFar: [],
        lastWeekMonthOrYear: [],
        numberOfDaysOrMonths: 0
    )

    init(
        for range: ChartRange,
        dateRanges: DateRanges,
        thisWeekMonthOrYearDailyTotals: [DailyTotal],
        lastWeekMonthOrYearDailyTotals: [DailyTotal]
    ) {
        let unit: Calendar.Component = range.barUnit
        let calendar: Calendar = dateRanges.calendar
        let thisPeriod: DateInterval = dateRanges.thisWeekMonthOrYear(for: range)
        let lastPeriod: DateInterval = dateRanges.lastWeekMonthOrYear(for: range)
        let daysOrMonthsInThisPeriod: Int = Self.count(unit, from: thisPeriod.start, to: thisPeriod.end, calendar: calendar)
        let daysOrMonthsInLastPeriod: Int = Self.count(unit, from: lastPeriod.start, to: lastPeriod.end, calendar: calendar)
        let todayIndex: Int = Self.count(unit, from: thisPeriod.start, to: dateRanges.now, calendar: calendar)

        thisWeekMonthOrYearSoFar = Self.runningTotals(
            of: thisWeekMonthOrYearDailyTotals,
            from: thisPeriod.start,
            upToIndex: min(todayIndex, daysOrMonthsInThisPeriod - 1),
            unit: unit,
            calendar: calendar
        )
        lastWeekMonthOrYear = Self.runningTotals(
            of: lastWeekMonthOrYearDailyTotals,
            from: lastPeriod.start,
            upToIndex: daysOrMonthsInLastPeriod - 1,
            unit: unit,
            calendar: calendar
        )
        numberOfDaysOrMonths = max(daysOrMonthsInThisPeriod, daysOrMonthsInLastPeriod)
    }

    private init(
        thisWeekMonthOrYearSoFar: [Point],
        lastWeekMonthOrYear: [Point],
        numberOfDaysOrMonths: Int
    ) {
        self.thisWeekMonthOrYearSoFar = thisWeekMonthOrYearSoFar
        self.lastWeekMonthOrYear = lastWeekMonthOrYear
        self.numberOfDaysOrMonths = numberOfDaysOrMonths
    }

    // Adds each day's spending to its day (or month), then runs a total from the first one.
    // Spending outside the period is left out.
    private static func runningTotals(
        of dailyTotals: [DailyTotal],
        from periodStart: Date,
        upToIndex lastIndex: Int,
        unit: Calendar.Component,
        calendar: Calendar
    ) -> [Point] {
        guard lastIndex >= 0 else {
            return []
        }
        var spentOnEachDayOrMonth: [Decimal] = Array(repeating: Decimal.zero, count: lastIndex + 1)
        for dailyTotal in dailyTotals {
            let index: Int = count(unit, from: periodStart, to: dailyTotal.day, calendar: calendar)
            if spentOnEachDayOrMonth.indices.contains(index) {
                spentOnEachDayOrMonth[index] += dailyTotal.total
            }
        }
        var runningTotal: Decimal = 0
        var points: [Point] = []
        for (index, spent) in spentOnEachDayOrMonth.enumerated() {
            runningTotal += spent
            points.append(Point(dayOrMonthIndex: index, runningTotal: runningTotal))
        }
        return points
    }

    // Whole days (or months) between two dates.
    private static func count(
        _ unit: Calendar.Component,
        from start: Date,
        to end: Date,
        calendar: Calendar
    ) -> Int {
        calendar.dateComponents([unit], from: start, to: end).value(for: unit) ?? 0
    }
}
