import Foundation
import SaidspendModels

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
    // The date of the oldest expense, or nil when there are none.
    func oldestExpenseDate() async throws -> Date?

    /// How and how often an expense repeats, from its `repeatingExpenseID`.
    func repeatingExpense(id: RepeatingExpense.ID) async throws -> RepeatingExpense?
    /// Every one that still repeats, with its next expense, soonest first. One that has ended is
    /// left out once its last day has passed.
    func repeatingExpenses(asOf date: Date) async throws -> [UpcomingRepeatingExpense]
    /// The saved ones after this expense that it repeats as, oldest first, with the one in
    /// Upcoming last. Empty when it doesn't repeat.
    func laterExpenses(than id: Expense.ID) async throws -> [Expense]
    /// What the last delete removed, until it's restored or everything is deleted. Not saved, so
    /// it's nil after a launch.
    func lastDeletedExpense() async -> DeletedExpense?

    // MARK: Totals (calculated in the store)

    // Every expense dated before `end`, added up by currency code, such as ["USD": 74, "EUR": 12].
    // Only one category's when `categoryID` is set.
    func totalsByCurrency(before end: Date, categoryID: ExpenseCategory.ID?) async throws -> [String: Decimal]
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

    // MARK: Changing this and all later ones

    /// Changes this expense and every later one it repeats as, saved or still to come. Earlier
    /// ones stay as they are.
    ///
    /// The draft's `repeatSchedule` is the new schedule. With none, the expense stops
    /// repeating: this one is changed, and the later ones already saved stay as they are.
    ///
    /// An expense that doesn't repeat yet starts to, from its next date after today. Past dates
    /// aren't added.
    @discardableResult
    func updateThisAndLater(_ id: Expense.ID, with draft: ExpenseDraft) async throws -> Expense
    /// Deletes this expense and every later one, and stops it repeating. Earlier ones stay.
    @discardableResult
    func deleteThisAndLater(_ id: Expense.ID) async throws -> DeletedRepeatingExpense
    func restore(_ deleted: DeletedRepeatingExpense) async throws
    /// Adds no more, and removes the one in Upcoming. Expenses up to today stay.
    func stopRepeating(_ id: RepeatingExpense.ID) async throws

    // MARK: Writing to the whole store

    // Adds the repeating expenses due by `date`, including any missed, and the next one of each.
    // Call it on launch and when the day changes. It saves nothing when nothing is due.
    func addDueRepeatingExpenses(asOf date: Date) async throws
    // Deletes all expenses and custom categories. Built-ins stay.
    func deleteAll() async throws
}
