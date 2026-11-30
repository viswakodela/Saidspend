import Foundation
import SaidspendRepository
import Testing
@testable import Saidspend

@Suite("Recent expenses", .tags(.home))
struct RecentExpensesTests {
    private let category: ExpenseCategory = ExpenseCategory(
        name: "Other",
        symbolName: "square.grid.2x2",
        sortOrder: 0
    )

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
    private func saturday() throws -> HomePeriods {
        HomePeriods(
            now: try day(2026, 11, 28, hour: 15),
            calendar: testCalendar
        )
    }

    private func recent(
        _ expenses: [Expense],
        periods: HomePeriods
    ) -> RecentExpenses {
        RecentExpenses.make(
            from: expenses,
            periods: periods,
            currencyCode: "USD"
        )
    }

    @Test func todayComesFirstThenEarlierDaysUpToThree() throws {
        let result: RecentExpenses = recent(
            [
                expense(9, on: try day(2026, 11, 28)),
                expense(64, on: try day(2026, 11, 28)),
                expense(18, on: try day(2026, 11, 27)),
                expense(22, on: try day(2026, 11, 26)),
                expense(47, on: try day(2026, 11, 24)),
            ],
            periods: try saturday()
        )

        #expect(result.days.map(\.date) == [
            try day(2026, 11, 28, hour: 0),
            try day(2026, 11, 27, hour: 0),
            try day(2026, 11, 26, hour: 0),
        ])
        #expect(result.count == 4)
        #expect(result.total == 113)
        #expect(result.days.first?.total == 73)
        #expect(result.totalCount == 5)
        #expect(result.hasMore)
        #expect(result.scope == .week)
    }

    @Test func onlyTodayIsTheTodayScope() throws {
        let result: RecentExpenses = recent(
            [expense(9, on: try day(2026, 11, 28))],
            periods: try saturday()
        )

        #expect(result.scope == .today)
        #expect(!result.hasMore)
    }

    @Test func daysBeforeThisWeekMakeItTheMonthScope() throws {
        let result: RecentExpenses = recent(
            [
                expense(64, on: try day(2026, 11, 20)),
                expense(46, on: try day(2026, 11, 18)),
            ],
            periods: try saturday()
        )

        #expect(result.scope == .month)
        #expect(result.days.count == 2)
    }

    @Test func futureDatesAreLeftOut() throws {
        let result: RecentExpenses = recent(
            [
                expense(1200, on: try day(2026, 11, 30)),
                expense(9, on: try day(2026, 11, 26)),
            ],
            periods: try saturday()
        )

        #expect(result.days.map(\.date) == [try day(2026, 11, 26, hour: 0)])
        #expect(result.totalCount == 1)
    }

    @Test func onlyFutureExpensesLeaveTheListEmpty() throws {
        let result: RecentExpenses = recent(
            [expense(1200, on: try day(2026, 11, 30))],
            periods: try saturday()
        )

        #expect(result.isEmpty)
        #expect(result.scope == .month)
    }

    @Test func thisWeeksDaysInLastMonthAreIncluded() throws {
        // Tuesday 1 December 2026; the week started Monday 30 November.
        let periods: HomePeriods = HomePeriods(
            now: try day(2026, 12, 1, hour: 9),
            calendar: testCalendar
        )
        let result: RecentExpenses = recent(
            [
                expense(30, on: try day(2026, 11, 30)),
                expense(99, on: try day(2026, 11, 29)),
            ],
            periods: periods
        )

        #expect(result.days.map(\.date) == [try day(2026, 11, 30, hour: 0)])
        #expect(result.scope == .week)
    }

    @Test func otherCurrenciesAreKeptOutOfTheTotal() throws {
        let result: RecentExpenses = recent(
            [
                expense(64, on: try day(2026, 11, 24)),
                expense(12, on: try day(2026, 11, 24), currencyCode: "EUR"),
            ],
            periods: try saturday()
        )

        #expect(result.total == 64)
        #expect(result.otherCurrencies == ["EUR": 12])
        #expect(result.days.first?.otherCurrencies == ["EUR": 12])
        #expect(result.count == 2)
    }
}
