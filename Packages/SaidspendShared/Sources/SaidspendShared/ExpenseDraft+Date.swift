import Foundation
import SaidspendRepository

extension ExpenseDraft {
    /// True when the date is after today, so the form can say so. Any time today isn't.
    public func isInFuture(
        now: Date = .now,
        calendar: Calendar = .current
    ) -> Bool {
        calendar.startOfDay(for: date) > calendar.startOfDay(for: now)
    }
}
