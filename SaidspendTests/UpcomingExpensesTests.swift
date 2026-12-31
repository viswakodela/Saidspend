import Foundation
import SaidspendRepository
import SaidspendShared
import SaidspendTestSupport
import Testing
@testable import Saidspend

@Suite("Upcoming expenses", .tags(.home))
struct UpcomingExpensesTests {
    // MARK: - Dates

    @Test
    func datesTheListCanShow_coversTheRestOfTheMonth() throws {
        // When
        let sut: DateInterval = makeSUT(datesOn: try day(2026, 12, 1))

        // Then
        #expect(sut.start == (try day(2026, 12, 2, hour: 0)))
        #expect(sut.end == (try day(2027, 1, 1, hour: 0)))
    }

    @Test
    func datesTheListCanShow_coversSevenDays_whenTheMonthIsEnding() throws {
        // When
        let sut: DateInterval = makeSUT(datesOn: try day(2026, 12, 30))

        // Then
        // December 31 to January 6.
        #expect(sut.start == (try day(2026, 12, 31, hour: 0)))
        #expect(sut.end == (try day(2027, 1, 7, hour: 0)))
    }

    // MARK: - Expenses

    @Test
    func make_listsTheSoonestFirst() throws {
        // Given
        let expenses: [Expense] = [
            expense(1200, on: try day(2026, 12, 30)),
            expense(65, on: try day(2026, 12, 24)),
        ]

        // When
        let sut: UpcomingExpenses = makeSUT(expenses, now: try day(2026, 12, 23))

        // Then
        #expect(sut.expenses.map(\.amount) == [65, 1200])
        #expect(sut.total == 1265)
    }

    @Test
    func make_leavesOutTodayAndDatesPastTheList() throws {
        // Given
        let expenses: [Expense] = [
            expense(10, on: try day(2026, 12, 23)),
            expense(65, on: try day(2026, 12, 31)),
            expense(500, on: try day(2027, 1, 1)),
        ]

        // When
        let sut: UpcomingExpenses = makeSUT(expenses, now: try day(2026, 12, 23))

        // Then
        #expect(sut.expenses.map(\.amount) == [65])
    }

    @Test
    func make_keepsOtherCurrenciesOutOfTheTotal() throws {
        // Given
        let expenses: [Expense] = [
            expense(65, on: try day(2026, 12, 24)),
            expense(12, on: try day(2026, 12, 24), currencyCode: "EUR"),
        ]

        // When
        let sut: UpcomingExpenses = makeSUT(expenses, now: try day(2026, 12, 23))

        // Then
        #expect(sut.total == 65)
        #expect(sut.otherCurrencies == ["EUR": 12])
    }

    // MARK: - Helpers

    private let category: ExpenseCategory = ExpenseCategory(
        name: "Other",
        symbolName: "square.grid.2x2",
        sortOrder: 0
    )

    private func makeSUT(datesOn now: Date) -> DateInterval {
        UpcomingExpenses.datesTheListCanShow(for: DateRanges(now: now, calendar: testCalendar))
    }

    private func makeSUT(
        _ expenses: [Expense],
        now: Date
    ) -> UpcomingExpenses {
        UpcomingExpenses.make(
            from: expenses,
            dateRanges: DateRanges(now: now, calendar: testCalendar),
            currencyCode: "USD"
        )
    }

    private func expense(
        _ amount: Decimal,
        on date: Date,
        currencyCode: String = "USD"
    ) -> Expense {
        Expense(
            title: "Test",
            amount: amount,
            currencyCode: currencyCode,
            date: date,
            category: category
        )
    }
}
