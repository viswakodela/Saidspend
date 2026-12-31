import Foundation
import SaidspendRepository
import SaidspendTestSupport
import Testing
@testable import SaidspendShared

@Suite("Expense draft date", .tags(.addExpense))
struct ExpenseDraftDateTests {
    @Test
    func isInFuture_isTrue_forTomorrow() throws {
        // When
        let isInFuture: Bool = makeSUT(date: try day(2026, 12, 14, hour: 0))
            .isInFuture(now: try day(2026, 12, 13, hour: 23), calendar: testCalendar)

        // Then
        #expect(isInFuture)
    }

    @Test
    func isInFuture_isFalse_forLaterToday() throws {
        // When
        let isInFuture: Bool = makeSUT(date: try day(2026, 12, 13, hour: 23))
            .isInFuture(now: try day(2026, 12, 13, hour: 9), calendar: testCalendar)

        // Then
        #expect(!isInFuture)
    }

    @Test
    func isInFuture_isFalse_forYesterday() throws {
        // When
        let isInFuture: Bool = makeSUT(date: try day(2026, 12, 12))
            .isInFuture(now: try day(2026, 12, 13), calendar: testCalendar)

        // Then
        #expect(!isInFuture)
    }

    // MARK: - Helpers

    private func makeSUT(date: Date) -> ExpenseDraft {
        ExpenseDraft(date: date)
    }
}
