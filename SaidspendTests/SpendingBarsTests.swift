import Foundation
import SaidspendRepository
import Testing
@testable import Saidspend

@Suite("Spending bars", .tags(.home))
struct SpendingBarsTests {
    @Test
    func month_hasOneEmptyBarPerDay() throws {
        // When
        let sut: [SpendingBar] = try makeSUT(range: .month)

        // Then
        #expect(sut.count == 30)
        #expect(sut.allSatisfy { $0.total == 0 })
    }

    @Test
    func week_hasSevenBars() throws {
        // When
        let sut: [SpendingBar] = try makeSUT(range: .week)

        // Then
        #expect(sut.count == 7)
    }

    @Test
    func year_hasTwelveBars() throws {
        // When
        let sut: [SpendingBar] = try makeSUT(range: .year)

        // Then
        #expect(sut.count == 12)
    }

    @Test
    func month_marksTodayCurrentAndLaterDaysFuture() throws {
        // When
        let sut: [SpendingBar] = try makeSUT(range: .month)

        // Then
        #expect(sut.filter(\.isCurrent).count == 1)
        #expect(sut[27].isCurrent)
        #expect(!sut[26].isFuture)
        #expect(sut[28].isFuture)
        #expect(sut[29].isFuture)
    }

    @Test
    func month_putsTotalsOnTheirDay() throws {
        // Given
        let totals: [DailyTotal] = [
            DailyTotal(day: try day(2026, 11, 3, hour: 0), total: 12.5),
            DailyTotal(day: try day(2026, 11, 28, hour: 0), total: 92.33),
        ]

        // When
        let sut: [SpendingBar] = try makeSUT(range: .month, dailyTotals: totals)

        // Then
        #expect(sut[2].total == 12.5)
        #expect(sut[27].total == 92.33)
        #expect(sut.reduce(Decimal.zero) { $0 + $1.total } == 104.83)
    }

    @Test
    func year_addsDaysUpIntoMonths() throws {
        // Given
        let totals: [DailyTotal] = [
            DailyTotal(day: try day(2026, 3, 2, hour: 0), total: 10),
            DailyTotal(day: try day(2026, 3, 30, hour: 0), total: 15),
            DailyTotal(day: try day(2026, 11, 1, hour: 0), total: 7),
        ]

        // When
        let sut: [SpendingBar] = try makeSUT(range: .year, dailyTotals: totals)

        // Then
        #expect(sut[2].total == 25)
        #expect(sut[10].total == 7)
        #expect(sut[10].isCurrent)
        #expect(sut[11].isFuture)
    }

    // MARK: - Helpers

    // Saturday 28 November 2026, mid-afternoon.
    private func makeSUT(
        range: ChartRange,
        dailyTotals: [DailyTotal] = []
    ) throws -> [SpendingBar] {
        let periods: HomePeriods = HomePeriods(
            now: try day(2026, 11, 28, hour: 15),
            calendar: testCalendar
        )
        return SpendingBars.make(
            range: range,
            periods: periods,
            dailyTotals: dailyTotals
        )
    }
}
