import Foundation
import SwiftData
import SaidspendRepository

// CloudKit rules: every stored property has a default or is optional,
// relationships are optional, and nothing is unique-constrained.
@Model
final class ExpenseEntity {
    var id: UUID = UUID()
    var title: String = ""
    var amount: Decimal = 0
    var currencyCode: String = ""
    var place: String = ""
    var date: Date = Date.now
    var notes: String = ""
    var sourceRawValue: String = ExpenseSource.manual.rawValue
    var spokenText: String?
    var createdAt: Date = Date.now
    var updatedAt: Date?
    var category: CategoryEntity?
    // Set when this expense was added by a repeating one.
    var repeatingExpense: RepeatingExpenseEntity?

    init(
        id: UUID = UUID(),
        category: CategoryEntity?,
        createdAt: Date = .now
    ) {
        self.id = id
        self.category = category
        self.createdAt = createdAt
    }

    var source: ExpenseSource {
        get {
            ExpenseSource(rawValue: sourceRawValue) ?? .manual
        }
        set {
            sourceRawValue = newValue.rawValue
        }
    }

    func apply(_ draft: ExpenseDraft, category: CategoryEntity?) {
        title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        amount = draft.amount ?? 0
        currencyCode = draft.currencyCode
        place = draft.place.trimmingCharacters(in: .whitespacesAndNewlines)
        // Expenses keep the day only, with no time of day (see DECISIONS.md).
        date = Calendar.current.startOfDay(for: draft.date)
        notes = draft.notes
        source = draft.source
        spokenText = draft.spokenText
        self.category = category
    }

    func apply(_ repeating: RepeatingExpenseEntity, on date: Date) {
        title = repeating.title
        amount = repeating.amount
        currencyCode = repeating.currencyCode
        place = repeating.place
        self.date = Calendar.current.startOfDay(for: date)
        notes = repeating.notes
    }
}
