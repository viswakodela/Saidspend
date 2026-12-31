import Foundation
import SaidspendRepository
import SaidspendShared
import SaidspendTestSupport
import Testing
@testable import Saidspend

@Suite("Bar chart data", .tags(.home))
struct BarChartDataTests {
    @Test
    func month_hasOneEmptyBarPerDay() throws {
        // When
        let sut: [BarChartData.Bar] = try makeSUT(range: .month)

        // Then
        #expect(sut.count == 30)
        #expect(sut.allSatisfy { $0.amountSpent == 0 })
    }

    @Test
    func week_hasSevenBars() throws {
        // When
        let sut: [BarChartData.Bar] = try makeSUT(range: .week)

        // Then
        #expect(sut.count == 7)
    }

    @Test
    func year_hasTwelveBars() throws {
        // When
        let sut: [BarChartData.Bar] = try makeSUT(range: .year)

        // Then
        #expect(sut.count == 12)
    }

    @Test
    func month_marksTodayCurrentAndLaterDaysFuture() throws {
        // When
        let sut: [BarChartData.Bar] = try makeSUT(range: .month)

        // Then
        #expect(sut.filter(\.isTodayOrThisMonth).count == 1)
        #expect(sut[27].isTodayOrThisMonth)
        #expect(!sut[26].isStillToCome)
        #expect(sut[28].isStillToCome)
        #expect(sut[29].isStillToCome)
    }

    @Test
    func month_putsTotalsOnTheirDay() throws {
        // Given
        let totals: [DailyTotal] = [
            DailyTotal(day: try day(2026, 11, 3, hour: 0), total: 12.5),
            DailyTotal(day: try day(2026, 11, 28, hour: 0), total: 92.33),
        ]

        // When
        let sut: [BarChartData.Bar] = try makeSUT(range: .month, dailyTotals: totals)

        // Then
        #expect(sut[2].amountSpent == 12.5)
        #expect(sut[27].amountSpent == 92.33)
        #expect(sut.reduce(Decimal.zero) { $0 + $1.amountSpent } == 104.83)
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
        let sut: [BarChartData.Bar] = try makeSUT(range: .year, dailyTotals: totals)

        // Then
        #expect(sut[2].amountSpent == 25)
        #expect(sut[10].amountSpent == 7)
        #expect(sut[10].isTodayOrThisMonth)
        #expect(sut[11].isStillToCome)
    }

    // MARK: - Helpers

    // Saturday 28 November 2026, mid-afternoon.
    private func makeSUT(
        range: ChartRange,
        dailyTotals: [DailyTotal] = []
    ) throws -> [BarChartData.Bar] {
        let dateRanges: DateRanges = DateRanges(
            now: try day(2026, 11, 28, hour: 15),
            calendar: testCalendar
        )
        return BarChartData.bars(
            for: range,
            dateRanges: dateRanges,
            dailyTotals: dailyTotals
        )
    }
}
