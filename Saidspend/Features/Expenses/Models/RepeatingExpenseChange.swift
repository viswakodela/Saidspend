import Foundation
import SaidspendRepository
import SaidspendShared

/// A change to an expense that repeats, before it's saved. Its message says what "This and all
/// later ones" would do.
struct RepeatingExpenseChange {
    /// The expense as it's saved now.
    let expense: Expense
    let newDate: Date
    let repeatingExpense: RepeatingExpense
    /// The saved ones after it, oldest first.
    let laterExpenses: [Expense]
    let dateRanges: DateRanges

    // MARK: - Constants

    private static let mostDatesToList: Int = 3

    // MARK: - Message

    var message: String {
        if let movedMessage {
            return movedMessage
        }
        let dates: [String] = laterExpenses.map { text(for: $0) }
        guard let firstDate = dates.first, let lastDate = dates.last else {
            return repeatingExpense.schedule.frequency.sentence(for: expense.displayName)
        }
        guard dates.count <= Self.mostDatesToList else {
            return String(localized: .repeatingAlsoChangesCount(dates.count, firstDate, lastDate))
        }
        return String(localized: .repeatingAlsoChanges(dates.formatted(.list(type: .and))))
    }

    // MARK: - Helpers

    // Nil when the date hasn't moved, or no later one would follow it.
    private var movedMessage: String? {
        let calendar: Calendar = dateRanges.calendar
        let frequency: RepeatFrequency = repeatingExpense.schedule.frequency
        let endDate: Date = repeatingExpense.schedule.endDate ?? .distantFuture
        // Expenses are saved at the start of their day, so times don't count.
        let newDate: Date = calendar.startOfDay(for: newDate)
        guard !calendar.isDate(newDate, inSameDayAs: expense.date),
              let nextDate = frequency.date(startingOn: newDate, afterRepeating: 1, calendar: calendar),
              nextDate <= endDate else {
            return nil
        }
        let oldDay: String = dateRanges.monthAndDay(for: expense.date)
        let newDay: String = dateRanges.monthAndDay(for: newDate)
        let nextDay: String = dateRanges.monthAndDay(for: nextDate)
        guard frequency == .everyMonth || frequency == .everyThreeMonths,
              let dayOfMonth = ordinal(calendar.component(.day, from: newDate)) else {
            return String(localized: .repeatingMoved(oldDay, newDay, nextDay))
        }
        return String(localized: .repeatingMovedToDay(oldDay, newDay, dayOfMonth, nextDay))
    }

    private func text(for expense: Expense) -> String {
        let date: String = dateRanges.monthAndDay(for: expense.date)
        return expense.date > dateRanges.now ? String(localized: .repeatingUpcomingDate(date)) : date
    }

    // 25 as "25th".
    private func ordinal(_ number: Int) -> String? {
        let formatter: NumberFormatter = NumberFormatter()
        formatter.numberStyle = .ordinal
        return formatter.string(from: NSNumber(value: number))
    }
}
