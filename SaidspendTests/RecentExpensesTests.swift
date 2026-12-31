import Foundation
import SaidspendRepository
import SaidspendShared
import SaidspendTestSupport
import Testing
@testable import Saidspend

@Suite("Recent expenses", .tags(.home))
struct RecentExpensesTests {
    @Test
    func make_showsEveryDayOfTheMonth_newestFirst() throws {
        // Given
        let expenses: [Expense] = [
            expense(9, on: try day(2026, 11, 28)),
            expense(64, on: try day(2026, 11, 28)),
            expense(18, on: try day(2026, 11, 27)),
            expense(22, on: try day(2026, 11, 26)),
            expense(47, on: try day(2026, 11, 24)),
            expense(30, on: try day(2026, 11, 12)),
            expense(5, on: try day(2026, 11, 1)),
            expense(99, on: try day(2026, 10, 31)),
        ]

        // When
        let sut: RecentExpenses = makeSUT(expenses, dateRanges: try saturday())

        // Then
        #expect(sut.days.map(\.date) == [
            try day(2026, 11, 28, hour: 0),
            try day(2026, 11, 27, hour: 0),
            try day(2026, 11, 26, hour: 0),
            try day(2026, 11, 24, hour: 0),
            try day(2026, 11, 12, hour: 0),
            try day(2026, 11, 1, hour: 0),
        ])
        #expect(sut.count == 7)
        #expect(sut.total == 195)
        #expect(sut.days.first?.total == 73)
        #expect(sut.scope == .month)
    }

    @Test
    func make_usesWeekScope_whenMoreThanThreeDaysAreAllInThisWeek() throws {
        // Given
        let expenses: [Expense] = [
            expense(9, on: try day(2026, 11, 28)),
            expense(18, on: try day(2026, 11, 27)),
            expense(22, on: try day(2026, 11, 26)),
            expense(47, on: try day(2026, 11, 24)),
        ]

        // When
        let sut: RecentExpenses = makeSUT(expenses, dateRanges: try saturday())

        // Then
        #expect(sut.scope == .week)
        #expect(sut.days.count == 4)
        #expect(sut.total == 96)
    }

    @Test
    func make_usesTodayScope_whenOnlyTodayHasExpenses() throws {
        // Given
        let expenses: [Expense] = [expense(9, on: try day(2026, 11, 28))]

        // When
        let sut: RecentExpenses = makeSUT(expenses, dateRanges: try saturday())

        // Then
        #expect(sut.scope == .today)
    }

    @Test
    func make_usesMonthScope_whenDaysAreBeforeThisWeek() throws {
        // Given
        let expenses: [Expense] = [
            expense(64, on: try day(2026, 11, 20)),
            expense(46, on: try day(2026, 11, 18)),
        ]

        // When
        let sut: RecentExpenses = makeSUT(expenses, dateRanges: try saturday())

        // Then
        #expect(sut.scope == .month)
        #expect(sut.days.count == 2)
    }

    @Test
    func make_leavesOutFutureDates() throws {
        // Given
        let expenses: [Expense] = [
            expense(1200, on: try day(2026, 11, 30)),
            expense(9, on: try day(2026, 11, 26)),
        ]

        // When
        let sut: RecentExpenses = makeSUT(expenses, dateRanges: try saturday())

        // Then
        #expect(sut.days.map(\.date) == [try day(2026, 11, 26, hour: 0)])
        #expect(sut.count == 1)
    }

    @Test
    func make_isEmpty_whenAllExpensesAreInTheFuture() throws {
        // Given
        let expenses: [Expense] = [expense(1200, on: try day(2026, 11, 30))]

        // When
        let sut: RecentExpenses = makeSUT(expenses, dateRanges: try saturday())

        // Then
        #expect(sut.isEmpty)
        #expect(sut.scope == .month)
    }

    @Test
    func make_includesThisWeeksDaysFromLastMonth() throws {
        // Given
        // Tuesday 1 December 2026; the week started Monday 30 November.
        let dateRanges: DateRanges = DateRanges(
            now: try day(2026, 12, 1, hour: 9),
            calendar: testCalendar
        )
        let expenses: [Expense] = [
            expense(30, on: try day(2026, 11, 30)),
            expense(99, on: try day(2026, 11, 29)),
        ]

        // When
        let sut: RecentExpenses = makeSUT(expenses, dateRanges: dateRanges)

        // Then
        #expect(sut.days.map(\.date) == [try day(2026, 11, 30, hour: 0)])
        #expect(sut.scope == .week)
    }

    @Test
    func make_keepsOtherCurrenciesOutOfTheTotal() throws {
        // Given
        let expenses: [Expense] = [
            expense(64, on: try day(2026, 11, 24)),
            expense(12, on: try day(2026, 11, 24), currencyCode: "EUR"),
        ]

        // When
        let sut: RecentExpenses = makeSUT(expenses, dateRanges: try saturday())

        // Then
        #expect(sut.total == 64)
        #expect(sut.otherCurrencies == ["EUR": 12])
        #expect(sut.days.first?.otherCurrencies == ["EUR": 12])
        #expect(sut.count == 2)
    }

    // MARK: - Helpers

    private let category: ExpenseCategory = ExpenseCategory(
        name: "Other",
        symbolName: "square.grid.2x2",
        sortOrder: 0
    )

    private func makeSUT(
        _ expenses: [Expense],
        dateRanges: DateRanges
    ) -> RecentExpenses {
        RecentExpenses.make(
            from: expenses,
            dateRanges: dateRanges,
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

    // Saturday 28 November 2026; the test calendar's week starts Monday the 23rd.
    private func saturday() throws -> DateRanges {
        DateRanges(
            now: try day(2026, 11, 28, hour: 15),
            calendar: testCalendar
        )
    }
}
