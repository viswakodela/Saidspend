import Foundation
import SwiftData
import SaidspendRepository

// What to add each time an expense repeats, and how often. The expenses it has
// added are ordinary `ExpenseEntity`s that point back to it.
@Model
final class RepeatingExpenseEntity {
    var id: UUID = UUID()
    var title: String = ""
    var amount: Decimal = 0
    var currencyCode: String = ""
    var place: String = ""
    var notes: String = ""
    // A String, not the enum, so a value from a newer app version still loads on an older one.
    var frequencyRawValue: String = ""
    var firstDate: Date = Date.now
    var endDate: Date?
    // How many expenses it has added, including any deleted since. It only goes
    // up, so a deleted expense never comes back.
    var addedCount: Int = 0
    var createdAt: Date = Date.now
    var category: CategoryEntity?

    @Relationship(deleteRule: .nullify, inverse: \ExpenseEntity.repeatingExpense)
    var expenses: [ExpenseEntity]? = []

    init(repeating expense: ExpenseEntity, schedule: RepeatSchedule) {
        self.title = expense.title
        self.amount = expense.amount
        self.currencyCode = expense.currencyCode
        self.place = expense.place
        self.notes = expense.notes
        self.frequencyRawValue = schedule.frequency.rawValue
        self.firstDate = expense.date
        self.endDate = schedule.endDate.map { Calendar.current.startOfDay(for: $0) }
        self.addedCount = 1
    }

    var frequency: RepeatFrequency? {
        RepeatFrequency(rawValue: frequencyRawValue)
    }

    // Index 0 is the first expense, 1 the next one, and so on.
    func date(at index: Int, calendar: Calendar) -> Date? {
        frequency?.date(
            startingOn: firstDate,
            afterRepeating: index,
            calendar: calendar
        )
    }
}
