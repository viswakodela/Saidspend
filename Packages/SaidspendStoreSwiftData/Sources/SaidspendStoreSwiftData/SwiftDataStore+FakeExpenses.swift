import Foundation
import SwiftData
import SaidspendRepository

// Only for trying All expenses with a long history. Never merge this.
extension SwiftDataStore {
    private static let fakeTitles: [String] = [
        "Coffee",
        "Lunch",
        "Groceries",
        "Taxi",
        "Books",
        "Phone bill",
        "Movie tickets",
        "Pharmacy",
        "Train ticket",
        "Dinner",
        "Headphones",
    ]

    /// Fills an empty store with made-up expenses spread over the last 5 years, in one save.
    public func addFakeExpenses(count: Int, currencyCode: String) throws {
        guard try modelContext.fetchCount(FetchDescriptor<ExpenseEntity>()) == 0 else {
            return
        }
        let calendar: Calendar = Calendar.current
        let today: Date = calendar.startOfDay(for: .now)
        let days: Int = 5 * 365
        let categories: [CategoryEntity] = try allCategoryEntities()
        for index in 0..<count {
            let expense: ExpenseEntity = ExpenseEntity(category: nil)
            expense.title = Self.fakeTitles[index % Self.fakeTitles.count]
            expense.place = "Shop \(index % 40 + 1)"
            expense.amount = Decimal(300 + (index * 7919) % 9500) / 100
            expense.currencyCode = currencyCode
            expense.date = calendar.date(
                byAdding: .day,
                value: -(index * days / count),
                to: today
            ) ?? today
            modelContext.insert(expense)
            if !categories.isEmpty {
                expense.category = categories[index % categories.count]
            }
        }
        try commit(.expenses)
    }
}
