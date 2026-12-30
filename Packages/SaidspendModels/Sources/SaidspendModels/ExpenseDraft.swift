import Foundation

// An expense the user hasn't saved yet.
//
// Screens use a draft while the user is still filling in or checking an
// expense: the manual entry form, the voice confirm card (filled in from
// what the user said), and the edit screen (started from a saved expense
// with `init(editing:)`). Unlike `Expense`, fields can be empty here.
// `missingFields` says what still has to be filled in before saving: an
// amount above zero and a title (What). Where, notes are optional; date and
// category always have a value.
//
// Nothing is stored until the draft is passed to `ExpenseRepository.save(_:)`
// or `update(_:with:)`, which turn it into a saved `Expense`. Discarding a
// draft just means dropping it.
public struct ExpenseDraft: Sendable, Hashable {
    public enum Field: String, CaseIterable, Sendable, Hashable {
        case amount
        case title
    }

    public var title: String
    public var amount: Decimal?
    public var currencyCode: String
    public var place: String
    public var date: Date
    public var notes: String
    public var categoryID: ExpenseCategory.ID?
    public var source: ExpenseSource
    public var spokenText: String?
    /// How often the expense repeats, for `save(_:)` and `updateThisAndLater(_:with:)`.
    /// `update(_:with:)` ignores it: it changes one expense and leaves its schedule alone.
    public var repeatSchedule: RepeatSchedule?

    public init(
        title: String = "",
        amount: Decimal? = nil,
        currencyCode: String = Locale.current.currency?.identifier ?? "USD",
        place: String = "",
        date: Date = .now,
        notes: String = "",
        categoryID: ExpenseCategory.ID? = nil,
        source: ExpenseSource = .manual,
        spokenText: String? = nil,
        repeatSchedule: RepeatSchedule? = nil
    ) {
        self.title = title
        self.amount = amount
        self.currencyCode = currencyCode
        self.place = place
        self.date = date
        self.notes = notes
        self.categoryID = categoryID
        self.source = source
        self.spokenText = spokenText
        self.repeatSchedule = repeatSchedule
    }

    public init(editing expense: Expense) {
        self.init(
            title: expense.title,
            amount: expense.amount,
            currencyCode: expense.currencyCode,
            place: expense.place,
            date: expense.date,
            notes: expense.notes,
            categoryID: expense.category.id,
            source: expense.source,
            spokenText: expense.spokenText
        )
    }

    public var missingFields: Set<Field> {
        var missing: Set<Field> = []
        if (amount ?? 0) <= 0 {
            missing.insert(.amount)
        }
        if title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            missing.insert(.title)
        }
        return missing
    }

    public var isComplete: Bool {
        missingFields.isEmpty
    }
}
