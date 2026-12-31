import Foundation

/// Works out when each reminder is next due.
///
/// The dates are day and time parts without a time zone, so 8:00 PM stays 8:00 PM when the
/// clocks change or the phone travels.
struct ReminderDates {
    let now: Date
    let calendar: Calendar

    // MARK: - Constants

    /// iOS keeps at most 64 waiting notifications for an app. These use 43 with the weekly one.
    private static let daysAhead: Int = 30
    private static let monthsAhead: Int = 12
    private static let sunday: Int = 1

    /// The calendar must be Gregorian, because iOS reads the parts of a date that way.
    init(
        now: Date,
        calendar: Calendar = Calendar(identifier: .gregorian)
    ) {
        self.now = now
        self.calendar = calendar
    }

    /// The next 30 days, starting today if the time is still ahead.
    func daily(at time: ReminderTime) -> [DateComponents] {
        let firstDay: Int = isStillAheadToday(time) ? 0 : 1
        let today: Date = calendar.startOfDay(for: now)
        return (firstDay..<firstDay + Self.daysAhead).compactMap { daysFromToday in
            guard let day = calendar.date(byAdding: .day, value: daysFromToday, to: today) else {
                return nil
            }
            return dayAndTime(day, at: time)
        }
    }

    /// Every Sunday. iOS repeats this one itself.
    func everySunday(at time: ReminderTime) -> DateComponents {
        DateComponents(
            hour: time.hour,
            minute: time.minute,
            weekday: Self.sunday
        )
    }

    /// The last day of the next 12 months, starting with this month if it's still ahead.
    /// iOS can't repeat on "the last day of the month", so these are single dates.
    func monthEnds(at time: ReminderTime) -> [DateComponents] {
        guard let thisMonth = calendar.dateInterval(of: .month, for: now)?.start else {
            return []
        }
        let firstMonth: Int = isLastDayOfMonth && !isStillAheadToday(time) ? 1 : 0
        return (firstMonth..<firstMonth + Self.monthsAhead).compactMap { monthsFromNow in
            guard
                let month = calendar.date(byAdding: .month, value: monthsFromNow, to: thisMonth),
                let lastDay = lastDay(ofMonthWith: month)
            else {
                return nil
            }
            return dayAndTime(lastDay, at: time)
        }
    }

    // MARK: - Helpers

    private var isLastDayOfMonth: Bool {
        guard let lastDay = lastDay(ofMonthWith: now) else {
            return false
        }
        return calendar.isDate(now, inSameDayAs: lastDay)
    }

    private func lastDay(ofMonthWith date: Date) -> Date? {
        guard let nextMonth = calendar.dateInterval(of: .month, for: date)?.end else {
            return nil
        }
        return calendar.date(byAdding: .day, value: -1, to: nextMonth)
    }

    private func isStillAheadToday(_ time: ReminderTime) -> Bool {
        let timeNow: ReminderTime = ReminderTime(
            hour: calendar.component(.hour, from: now),
            minute: calendar.component(.minute, from: now)
        )
        return timeNow.minutesSinceMidnight < time.minutesSinceMidnight
    }

    private func dayAndTime(_ day: Date, at time: ReminderTime) -> DateComponents {
        var dayAndTime: DateComponents = calendar.dateComponents([.year, .month, .day], from: day)
        dayAndTime.hour = time.hour
        dayAndTime.minute = time.minute
        return dayAndTime
    }
}
