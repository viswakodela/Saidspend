import Foundation

public protocol ExpenseRepository: Sendable {
    // MARK: Reading

    func expense(id: Expense.ID) async throws -> Expense?
    func expenses(in interval: DateInterval) async throws -> [Expense]
    func search(
        _ text: String,
        in interval: DateInterval?,
        categoryID: ExpenseCategory.ID?
    ) async throws -> [Expense]
    func allExpenses() async throws -> [Expense]
    // Whether any expense has ever been saved, for first-launch states.
    func hasExpenses() async throws -> Bool
    // Whether more than `dayCount` different days before `end` have expenses.
    func hasExpenses(onMoreThan dayCount: Int, daysBefore end: Date) async throws -> Bool
    // The start of each month that has expenses dated before `end`, newest first.
    func monthsWithExpenses(before end: Date, calendar: Calendar) async throws -> [Date]

    // MARK: Totals (calculated in the store)

    func dailyTotals(in interval: DateInterval, currencyCode: String) async throws -> [DailyTotal]
    func categoryTotals(in interval: DateInterval, currencyCode: String) async throws -> [CategoryTotal]

    // MARK: Confirm card

    func possibleDuplicates(of draft: ExpenseDraft) async throws -> [Expense]

    // MARK: Writing

    @discardableResult
    func save(_ draft: ExpenseDraft) async throws -> Expense
    @discardableResult
    func update(_ id: Expense.ID, with draft: ExpenseDraft) async throws -> Expense
    @discardableResult
    func delete(_ id: Expense.ID) async throws -> Expense
    func restore(_ expense: Expense) async throws
    // Deletes all expenses and custom categories. Built-ins stay.
    func deleteAll() async throws
}
