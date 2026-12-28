import Foundation

// The date ranges Home asks the store about: today, this week, this month,
// this year. Everything takes `now` and a calendar so tests can pin both.
struct DateRanges: Hashable {
    let now: Date
    let calendar: Calendar

    // MARK: - Constants

    private static let secondsInAMinute: TimeInterval = 60
    private static let minutesInAnHour: TimeInterval = 60
    private static let hoursInADay: TimeInterval = 24
    private static let secondsInADay: TimeInterval = hoursInADay * minutesInAnHour * secondsInAMinute

    init(
        now: Date = .now,
        calendar: Calendar = .current
    ) {
        self.now = now
        self.calendar = calendar
    }

    var today: DateInterval {
        interval(of: .day)
    }

    var thisWeek: DateInterval {
        interval(of: .weekOfYear)
    }

    var thisMonth: DateInterval {
        interval(of: .month)
    }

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

    /// The part of a period that has happened, up to the end of today. Totals use it, because
    /// an expense counts only once its day arrives.
    ///
    /// On Saturday, November 28, `soFar(thisMonth)` gives November 1 to November 28, so rent
    /// dated November 30 isn't counted yet.
    func soFar(_ period: DateInterval) -> DateInterval {
        DateInterval(start: period.start, end: min(period.end, today.end))
    }

    var dayOfMonth: Int {
        calendar.component(.day, from: now)
    }

    var daysInMonth: Int {
        calendar.range(of: .day, in: .month, for: now)?.count ?? 30
    }

    func isThisYear(_ date: Date) -> Bool {
        calendar.isDate(date, equalTo: now, toGranularity: .year)
    }

    /// The whole month that `date` falls in.
    func month(of date: Date) -> DateInterval {
        DateRanges(now: date, calendar: calendar).thisMonth
    }

    /// The start of every month from this one back to the month `date` falls in, newest first.
    /// Just this month when `date` is later.
    ///
    /// On November 28, `months(backTo:)` with September 5 gives November 1, October 1 and
    /// September 1.
    func months(backTo date: Date) -> [Date] {
        var month: Date = thisMonth.start
        var months: [Date] = [month]
        while month > date, let previousMonth = calendar.date(byAdding: .month, value: -1, to: month) {
            month = previousMonth
            months.append(month)
        }
        return months
    }

    /// A date as "Fri, Nov 27", with the year only when it isn't this year: "Wed, Dec 15, 2027".
    func shortText(for date: Date) -> String {
        let weekdayMonthAndDay: Date.FormatStyle = .dateTime.weekday(.abbreviated).month(.abbreviated).day()
        guard isThisYear(date) else {
            return date.formatted(weekdayMonthAndDay.year())
        }
        return date.formatted(weekdayMonthAndDay)
    }

    /// A date as "Nov 28", with the year only when it isn't this year: "Jan 28, 2027".
    func monthAndDay(for date: Date) -> String {
        var monthAndDay: Date.FormatStyle = .dateTime.month(.abbreviated).day()
        monthAndDay.timeZone = calendar.timeZone
        return date.formatted(isThisYear(date) ? monthAndDay : monthAndDay.year())
    }

    /// The whole day, week, month or year that `now` falls in.
    /// If the calendar can't work it out, it falls back to just today.
    private func interval(of component: Calendar.Component) -> DateInterval {
        if let interval = calendar.dateInterval(of: component, for: now) {
            return interval
        }
        let startOfToday: Date = calendar.startOfDay(for: now)
        return DateInterval(start: startOfToday, duration: Self.secondsInADay)
    }
}
