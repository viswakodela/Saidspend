import Foundation
import SaidspendModels
import SaidspendRepository

/// Loads expenses one month at a time, newest first, for All on All expenses. Drawing years of
/// expenses at once freezes the screen.
struct ExpenseMonthPager {
    struct Page {
        /// The page's expenses, the newest first. Empty only when no older month has any.
        let expenses: [Expense]
        /// The start of the oldest month in the page. The next page ends here.
        let start: Date
        /// Whether there are expenses before `start`, in any category.
        let hasMore: Bool
    }

    let expenses: any ExpenseRepository
    let calendar: Calendar
    /// The only category to load, or nil for all of them.
    let categoryID: ExpenseCategory.ID?

    /// The expenses from the start of a month up to `end`. When there are none, it goes back a
    /// month at a time until it finds some.
    ///
    /// With expenses only in November and August, the page before November 1 is August.
    func page(
        from month: Date,
        to end: Date
    ) async throws -> Page {
        let expenses: any ExpenseRepository = expenses
        // `async let` keeps the main thread free while the store is busy with something else.
        async let oldestExpenseDate: Date? = expenses.oldestExpenseDate()
        let oldestDate: Date = try await oldestExpenseDate ?? month
        var start: Date = month
        var found: [Expense] = try await load(DateInterval(start: start, end: end))
        while found.isEmpty, oldestDate < start, let previousMonth = monthBefore(start) {
            found = try await load(DateInterval(start: previousMonth, end: start))
            start = previousMonth
        }
        return Page(
            expenses: found,
            start: start,
            hasMore: oldestDate < start
        )
    }

    /// The newest month with expenses before `month`.
    func page(before month: Date) async throws -> Page {
        try await page(from: monthBefore(month) ?? month, to: month)
    }

    private func monthBefore(_ month: Date) -> Date? {
        calendar.date(byAdding: .month, value: -1, to: month)
    }

    private func load(_ interval: DateInterval) async throws -> [Expense] {
        let expenses: any ExpenseRepository = expenses
        let categoryID: ExpenseCategory.ID? = categoryID
        async let found: [Expense] = expenses.search(
            "",
            in: interval,
            categoryID: categoryID
        )
        return try await found
    }
}
