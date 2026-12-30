import Foundation

/// What to add each time an expense repeats, and how often.
public struct RepeatingExpense: Identifiable, Sendable, Hashable {
    public let id: UUID
    public var title: String
    public var amount: Decimal
    public var currencyCode: String
    public var place: String
    public var notes: String
    public var category: ExpenseCategory
    public var schedule: RepeatSchedule
    public var firstDate: Date
    /// How many expenses it has added, including any deleted since.
    public var addedCount: Int
    public let createdAt: Date

    public init(
        id: UUID,
        title: String,
        amount: Decimal,
        currencyCode: String,
        place: String,
        notes: String,
        category: ExpenseCategory,
        schedule: RepeatSchedule,
        firstDate: Date,
        addedCount: Int,
        createdAt: Date
    ) {
        self.id = id
        self.title = title
        self.amount = amount
        self.currencyCode = currencyCode
        self.place = place
        self.notes = notes
        self.category = category
        self.schedule = schedule
        self.firstDate = firstDate
        self.addedCount = addedCount
        self.createdAt = createdAt
    }
}

/// One that still repeats, with the next expense it adds.
public struct UpcomingRepeatingExpense: Identifiable, Sendable, Hashable {
    public let repeatingExpense: RepeatingExpense
    /// Its own amount can differ from the usual one, because the user can change only this one.
    public let nextExpense: Expense

    public var id: RepeatingExpense.ID {
        repeatingExpense.id
    }

    public var hasUsualAmount: Bool {
        nextExpense.amount == repeatingExpense.amount
            && nextExpense.currencyCode == repeatingExpense.currencyCode
    }

    public init(
        repeatingExpense: RepeatingExpense,
        nextExpense: Expense
    ) {
        self.repeatingExpense = repeatingExpense
        self.nextExpense = nextExpense
    }
}

/// Everything that deleting an expense and all later ones removed, so Undo can bring it back.
public struct DeletedRepeatingExpense: Sendable, Hashable {
    public let repeatingExpense: RepeatingExpense
    public let expenses: [Expense]
    /// The earlier expenses it had added. They stay, but no longer repeat.
    public let earlierExpenseIDs: [Expense.ID]

    public init(
        repeatingExpense: RepeatingExpense,
        expenses: [Expense],
        earlierExpenseIDs: [Expense.ID]
    ) {
        self.repeatingExpense = repeatingExpense
        self.expenses = expenses
        self.earlierExpenseIDs = earlierExpenseIDs
    }
}
