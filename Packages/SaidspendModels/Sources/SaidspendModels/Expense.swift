import Foundation

public struct Expense: Identifiable, Sendable, Hashable {
    public let id: UUID
    public var title: String
    public var amount: Decimal
    public var currencyCode: String
    public var place: String
    public var date: Date
    public var notes: String
    public var category: ExpenseCategory
    public var source: ExpenseSource
    public var spokenText: String?
    /// The repeating expense that added this one, or nil when it doesn't repeat.
    public var repeatingExpenseID: UUID?
    public let createdAt: Date
    public var updatedAt: Date?

    public init(
        id: UUID = UUID(),
        title: String,
        amount: Decimal,
        currencyCode: String,
        place: String = "",
        date: Date,
        notes: String = "",
        category: ExpenseCategory,
        source: ExpenseSource = .manual,
        spokenText: String? = nil,
        repeatingExpenseID: UUID? = nil,
        createdAt: Date = .now,
        updatedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.amount = amount
        self.currencyCode = currencyCode
        self.place = place
        self.date = date
        self.notes = notes
        self.category = category
        self.source = source
        self.spokenText = spokenText
        self.repeatingExpenseID = repeatingExpenseID
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
