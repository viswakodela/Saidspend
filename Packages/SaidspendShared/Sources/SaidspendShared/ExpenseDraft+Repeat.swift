import Foundation
import SaidspendRepository

// What the Repeat, Ends and End date rows read and set.
extension ExpenseDraft {
    /// Nil when it doesn't repeat. A new frequency keeps the end date.
    public var repeatFrequency: RepeatFrequency? {
        get {
            repeatSchedule?.frequency
        }
        set {
            guard let newValue else {
                repeatSchedule = nil
                return
            }
            repeatSchedule = RepeatSchedule(frequency: newValue, endDate: repeatSchedule?.endDate)
        }
    }

    /// Turning it on starts with a year after the expense.
    public var hasEndDate: Bool {
        get {
            repeatSchedule?.endDate != nil
        }
        set {
            repeatSchedule?.endDate = newValue ? Calendar.current.date(byAdding: .year, value: 1, to: date) : nil
        }
    }

    public var endDate: Date {
        get {
            repeatSchedule?.endDate ?? date
        }
        set {
            repeatSchedule?.endDate = newValue
        }
    }

    /// An expense can't end before its own date, so moving the date past the end moves the end too.
    public mutating func keepEndDateAfterDate() {
        guard let endDate = repeatSchedule?.endDate, endDate < date else {
            return
        }
        repeatSchedule?.endDate = date
    }

    /// When Repeat is turned on for an old expense, its first date after today. Nil when no dates
    /// are skipped, or when it ends before then.
    public func nextDateAfterSkipping(
        now: Date = .now,
        calendar: Calendar = .current
    ) -> Date? {
        guard let repeatSchedule else {
            return nil
        }
        let start: Date = calendar.startOfDay(for: date)
        var count: Int = 1
        while let nextDate = repeatSchedule.frequency.date(
            startingOn: start,
            afterRepeating: count,
            calendar: calendar
        ) {
            if nextDate > now {
                let endDate: Date = repeatSchedule.endDate ?? .distantFuture
                return count > 1 && nextDate <= endDate ? nextDate : nil
            }
            count += 1
        }
        return nil
    }
}
