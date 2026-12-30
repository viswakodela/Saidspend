import Foundation
import SaidspendModels
import SaidspendPreviews
import SaidspendRepository
import SaidspendTestSupport
import Testing
@testable import Saidspend

@MainActor
@Suite("Expense month pager", .tags(.allExpenses))
struct ExpenseMonthPagerTests {
    @Test
    func pageFromTo_loadsOnlyThatMonth_whenItHasExpenses() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(6, on: try day(2026, 11, 28), in: repositories)
        try await save(5, on: try day(2026, 10, 3), in: repositories)
        let november: Date = try day(2026, 11, 1, hour: 0)
        let sut: ExpenseMonthPager = makeSUT(repositories: repositories)

        // When
        let page: ExpenseMonthPager.Page = try await sut.page(from: november, to: try day(2026, 11, 29, hour: 0))

        // Then
        #expect(page.expenses.map(\.amount) == [6])
        #expect(page.start == november)
        #expect(page.hasMore)
    }

    @Test
    func pageBefore_skipsMonthsWithoutExpenses() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(6, on: try day(2026, 11, 28), in: repositories)
        try await save(5, on: try day(2026, 8, 3), in: repositories)
        let sut: ExpenseMonthPager = makeSUT(repositories: repositories)

        // When
        let page: ExpenseMonthPager.Page = try await sut.page(before: try day(2026, 11, 1, hour: 0))

        // Then
        #expect(page.expenses.map(\.amount) == [5])
        #expect(page.start == (try day(2026, 8, 1, hour: 0)))
        #expect(!page.hasMore)
    }

    @Test
    func pageBefore_isEmptyWithNoMore_whenNoOlderMonthHasTheCategory() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(5, on: try day(2026, 9, 3), in: repositories)
        let categories: [ExpenseCategory] = try await repositories.categories.categories()
        let groceries: ExpenseCategory = try #require(categories.first { $0.builtIn == .groceries })
        let sut: ExpenseMonthPager = makeSUT(repositories: repositories, categoryID: groceries.id)

        // When
        let page: ExpenseMonthPager.Page = try await sut.page(before: try day(2026, 11, 1, hour: 0))

        // Then
        #expect(page.expenses.isEmpty)
        #expect(!page.hasMore)
    }

    @Test
    func pageFromTo_isEmptyWithNoMore_whenNothingIsSaved() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let sut: ExpenseMonthPager = makeSUT(repositories: repositories)

        // When
        let page: ExpenseMonthPager.Page = try await sut.page(
            from: try day(2026, 11, 1, hour: 0),
            to: try day(2026, 11, 29, hour: 0)
        )

        // Then
        #expect(page.expenses.isEmpty)
        #expect(!page.hasMore)
    }

    // MARK: - Helpers

    private func makeSUT(
        repositories: Repositories,
        categoryID: ExpenseCategory.ID? = nil
    ) -> ExpenseMonthPager {
        ExpenseMonthPager(
            expenses: repositories.expenses,
            calendar: testCalendar,
            categoryID: categoryID
        )
    }

    private func save(
        _ amount: Decimal,
        on date: Date,
        in repositories: Repositories
    ) async throws {
        let draft: ExpenseDraft = ExpenseDraft(
            title: "Test",
            amount: amount,
            currencyCode: "USD",
            date: date
        )
        try await repositories.expenses.save(draft)
    }
}
