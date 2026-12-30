import Foundation
import SaidspendRepository
import SaidspendShared
import SaidspendTestSupport
import Testing
@testable import SaidspendShared

@Suite("Expense day", .tags(.home))
struct ExpenseDayTests {
    // MARK: - Grouping

    @Test
    func groupedByDay_putsTheNewestDayFirst() throws {
        // Given
        let expenses: [Expense] = [
            expense(18, on: try day(2026, 11, 27)),
            expense(9, on: try day(2026, 11, 28)),
            expense(47, on: try day(2026, 11, 24)),
        ]

        // When
        let sut: [ExpenseDay] = makeSUT(expenses)

        // Then
        #expect(sut.map(\.date) == [
            try day(2026, 11, 28, hour: 0),
            try day(2026, 11, 27, hour: 0),
            try day(2026, 11, 24, hour: 0),
        ])
    }

    @Test
    func groupedByDay_putsTheLastAddedExpenseFirst_withinADay() throws {
        // Given
        let morning: Expense = expense(
            9,
            on: try day(2026, 11, 28),
            createdAt: try day(2026, 11, 28, hour: 8)
        )
        let evening: Expense = expense(
            64,
            on: try day(2026, 11, 28),
            createdAt: try day(2026, 11, 28, hour: 19)
        )

        // When
        let sut: [ExpenseDay] = makeSUT([morning, evening])

        // Then
        #expect(sut.count == 1)
        #expect(sut.first?.expenses == [evening, morning])
    }

    @Test
    func groupedByDay_addsUpEachDay_withOtherCurrenciesOnTheirOwn() throws {
        // Given
        let expenses: [Expense] = [
            expense(64, on: try day(2026, 11, 28)),
            expense(10, on: try day(2026, 11, 28)),
            expense(12, on: try day(2026, 11, 28), currencyCode: "EUR"),
            expense(18, on: try day(2026, 11, 27)),
        ]

        // When
        let sut: [ExpenseDay] = makeSUT(expenses)

        // Then
        #expect(sut.map(\.total) == [74, 18])
        #expect(sut.map(\.otherCurrencies) == [["EUR": 12], [:]])
    }

    @Test
    func groupedByDay_isEmpty_whenThereAreNoExpenses() {
        #expect(makeSUT([]).isEmpty)
    }

    // MARK: - Title

    @Test
    func title_saysTodayAndYesterday_thenTheDate() throws {
        // Given
        let dateRanges: DateRanges = DateRanges(
            now: try day(2026, 11, 28, hour: 15),
            calendar: testCalendar
        )
        let sut: [ExpenseDay] = makeSUT([
            expense(9, on: try day(2026, 11, 28)),
            expense(18, on: try day(2026, 11, 27)),
            expense(47, on: try day(2026, 11, 24)),
        ])

        // When
        let titles: [String] = sut.map { $0.title(dateRanges: dateRanges) }

        // Then
        let olderDay: Date = try day(2026, 11, 24, hour: 0)
        #expect(titles == [
            "Today",
            "Yesterday",
            olderDay.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()),
        ])
    }

    @Test
    func titleWithDate_showsTheDate_evenForToday() throws {
        // Given
        let dateRanges: DateRanges = DateRanges(
            now: try day(2026, 11, 28, hour: 15),
            calendar: testCalendar
        )
        let sut: [ExpenseDay] = makeSUT([
            expense(9, on: try day(2026, 11, 28)),
            expense(18, on: try day(2026, 11, 27)),
        ])

        // When
        let titles: [String] = sut.map { $0.titleWithDate(dateRanges: dateRanges) }

        // Then
        let today: Date = try day(2026, 11, 28, hour: 0)
        let yesterday: Date = try day(2026, 11, 27, hour: 0)
        let format: Date.FormatStyle = .dateTime.weekday(.abbreviated).month(.abbreviated).day()
        #expect(titles == ["Today · \(today.formatted(format))", yesterday.formatted(format)])
    }

    @Test
    func titleWithDate_showsTheYear_whenItIsNotThisYear() throws {
        // Given
        let dateRanges: DateRanges = DateRanges(
            now: try day(2026, 11, 28, hour: 15),
            calendar: testCalendar
        )
        let sut: [ExpenseDay] = makeSUT([expense(9, on: try day(2025, 11, 28))])

        // When
        let titles: [String] = sut.map { $0.titleWithDate(dateRanges: dateRanges) }

        // Then
        let lastYear: Date = try day(2025, 11, 28, hour: 0)
        let format: Date.FormatStyle = .dateTime.weekday(.abbreviated).month(.abbreviated).day().year()
        #expect(titles == [lastYear.formatted(format)])
    }

    // MARK: - Helpers

    private func makeSUT(_ expenses: [Expense]) -> [ExpenseDay] {
        expenses.groupedByDay(
            calendar: testCalendar,
            currencyCode: "USD"
        )
    }

    private func expense(
        _ amount: Decimal,
        on date: Date,
        currencyCode: String = "USD",
        createdAt: Date = .now
    ) -> Expense {
        Expense(
            title: "Test",
            amount: amount,
            currencyCode: currencyCode,
            date: date,
            category: ExpenseCategory(
                name: "Other",
                symbolName: "square.grid.2x2",
                sortOrder: 0
            ),
            createdAt: createdAt
        )
    }
}
