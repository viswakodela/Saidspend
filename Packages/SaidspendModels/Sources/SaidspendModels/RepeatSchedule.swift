import Foundation

/// How often an expense repeats, and when it stops.
public struct RepeatSchedule: Sendable, Hashable {
    public var frequency: RepeatFrequency
    /// The last day it can be added on, or nil to repeat forever.
    public var endDate: Date?

    public init(frequency: RepeatFrequency, endDate: Date? = nil) {
        self.frequency = frequency
        self.endDate = endDate
    }
}

public enum RepeatFrequency: String, CaseIterable, Sendable {
    case everyWeek
    case everyTwoWeeks
    case everyMonth
    case everyThreeMonths
    case everyYear

    /// The date after repeating `count` times.
    ///
    /// For example, rent that starts on Jan 31 and repeats every month is due on Feb 28, then
    /// Mar 31. Counting from the first date, not the last one, brings it back to the 31st.
    public func date(
        startingOn firstDate: Date,
        afterRepeating count: Int,
        calendar: Calendar
    ) -> Date? {
        switch self {
        case .everyWeek:
            calendar.date(byAdding: .day, value: 7 * count, to: firstDate)
        case .everyTwoWeeks:
            calendar.date(byAdding: .day, value: 14 * count, to: firstDate)
        case .everyMonth:
            calendar.date(byAdding: .month, value: count, to: firstDate)
        case .everyThreeMonths:
            calendar.date(byAdding: .month, value: 3 * count, to: firstDate)
        case .everyYear:
            calendar.date(byAdding: .year, value: count, to: firstDate)
        }
    }
}
