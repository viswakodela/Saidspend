import Foundation
import SaidspendModels
import SaidspendRepository

/// Reads and saves through the real store, but throws where a test asks it to, because the
/// real store can't be made to fail.
nonisolated struct FailingExpenseRepository: ExpenseRepository {
    nonisolated struct Failure: Error {}

    let store: any ExpenseRepository
    var failsToDelete: Bool = false
    var failsToRestore: Bool = false
    var failsToUpdate: Bool = false
    var failsToStopRepeating: Bool = false
    var failsToDeleteAll: Bool = false
    var failsToLoadExpense: Bool = false

    // MARK: - Failing

    func delete(_ id: Expense.ID) async throws -> Expense {
        guard !failsToDelete else {
            throw Failure()
        }
        return try await store.delete(id)
    }

    func restore(_ expense: Expense) async throws {
        guard !failsToRestore else {
            throw Failure()
        }
        try await store.restore(expense)
    }

    func update(_ id: Expense.ID, with draft: ExpenseDraft) async throws -> Expense {
        guard !failsToUpdate else {
            throw Failure()
        }
        return try await store.update(id, with: draft)
    }

    func stopRepeating(_ id: RepeatingExpense.ID) async throws {
        guard !failsToStopRepeating else {
            throw Failure()
        }
        try await store.stopRepeating(id)
    }

    func deleteAll() async throws {
        guard !failsToDeleteAll else {
            throw Failure()
        }
        try await store.deleteAll()
    }

    func expense(id: Expense.ID) async throws -> Expense? {
        guard !failsToLoadExpense else {
            throw Failure()
        }
        return try await store.expense(id: id)
    }

    // MARK: - Passed on to the store

    func lastDeletedExpense() async -> DeletedExpense? {
        await store.lastDeletedExpense()
    }

    func repeatingExpenses(asOf date: Date) async throws -> [UpcomingRepeatingExpense] {
        try await store.repeatingExpenses(asOf: date)
    }

    func repeatingExpense(id: RepeatingExpense.ID) async throws -> RepeatingExpense? {
        try await store.repeatingExpense(id: id)
    }

    func laterExpenses(than id: Expense.ID) async throws -> [Expense] {
        try await store.laterExpenses(than: id)
    }

    func updateThisAndLater(_ id: Expense.ID, with draft: ExpenseDraft) async throws -> Expense {
        try await store.updateThisAndLater(id, with: draft)
    }

    func deleteThisAndLater(_ id: Expense.ID) async throws -> DeletedRepeatingExpense {
        try await store.deleteThisAndLater(id)
    }

    func restore(_ deleted: DeletedRepeatingExpense) async throws {
        try await store.restore(deleted)
    }

    func expenses(in interval: DateInterval) async throws -> [Expense] {
        try await store.expenses(in: interval)
    }

    func search(
        _ text: String,
        in interval: DateInterval?,
        categoryID: ExpenseCategory.ID?
    ) async throws -> [Expense] {
        try await store.search(
            text,
            in: interval,
            categoryID: categoryID
        )
    }

    func allExpenses() async throws -> [Expense] {
        try await store.allExpenses()
    }

    func hasExpenses() async throws -> Bool {
        try await store.hasExpenses()
    }

    func hasExpenses(onMoreThan dayCount: Int, daysBefore end: Date) async throws -> Bool {
        try await store.hasExpenses(onMoreThan: dayCount, daysBefore: end)
    }

    func oldestExpenseDate() async throws -> Date? {
        try await store.oldestExpenseDate()
    }

    func totalsByCurrency(before end: Date, categoryID: ExpenseCategory.ID?) async throws -> [String: Decimal] {
        try await store.totalsByCurrency(before: end, categoryID: categoryID)
    }

    func dailyTotals(in interval: DateInterval, currencyCode: String) async throws -> [DailyTotal] {
        try await store.dailyTotals(in: interval, currencyCode: currencyCode)
    }

    func categoryTotals(in interval: DateInterval, currencyCode: String) async throws -> [CategoryTotal] {
        try await store.categoryTotals(in: interval, currencyCode: currencyCode)
    }

    func possibleDuplicates(of draft: ExpenseDraft) async throws -> [Expense] {
        try await store.possibleDuplicates(of: draft)
    }

    func save(_ draft: ExpenseDraft) async throws -> Expense {
        try await store.save(draft)
    }

    func addDueRepeatingExpenses(asOf date: Date) async throws {
        try await store.addDueRepeatingExpenses(asOf: date)
    }
}
