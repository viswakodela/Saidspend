import Foundation

// The date intervals Home asks the store about: today, this week, this month,
// this year. Everything takes `now` and a calendar so tests can pin both.
struct HomePeriods: Hashable {
    let now: Date
    let calendar: Calendar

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

    var week: DateInterval {
        interval(of: .weekOfYear)
    }

    var month: DateInterval {
        interval(of: .month)
    }

    func interval(for range: ChartRange) -> DateInterval {
        interval(of: range.period)
    }

    var dayOfMonth: Int {
        calendar.component(.day, from: now)
    }

    var daysInMonth: Int {
        calendar.range(of: .day, in: .month, for: now)?.count ?? 30
    }

    private func interval(of component: Calendar.Component) -> DateInterval {
        if let interval = calendar.dateInterval(of: component, for: now) {
            return interval
        }
        let start: Date = calendar.startOfDay(for: now)
        return DateInterval(start: start, duration: 24 * 60 * 60)
    }
}
