import Foundation

public struct DailyTotal: Sendable, Hashable {
    public let day: Date
    public let total: Decimal

    public init(day: Date, total: Decimal) {
        self.day = day
        self.total = total
    }
}

public struct CategoryTotal: Sendable, Hashable {
    public let category: ExpenseCategory
    public let total: Decimal
    public let count: Int

    public init(
        category: ExpenseCategory,
        total: Decimal,
        count: Int
    ) {
        self.category = category
        self.total = total
        self.count = count
    }
}
