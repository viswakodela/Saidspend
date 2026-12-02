import Foundation
import SaidspendRepository
import Testing
@testable import Saidspend

// A private NotificationCenter stands in for the system's, so tests can post
// the day-change notification themselves.
@MainActor
@Suite("Home view model", .tags(.home))
struct HomeViewModelTests {
    @Test
    func onViewAppear_addsUpTodayWeekAndMonth() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        // Saturday 28 November 2026; the test calendar's week starts Monday the 23rd.
        try await save(10, on: try day(2026, 11, 28), in: repositories)
        try await save(5, on: try day(2026, 11, 24), in: repositories)
        try await save(20, on: try day(2026, 11, 2), in: repositories)
        try await save(99, on: try day(2026, 10, 31), in: repositories)
        let sut: HomeViewModel = makeSUT(
            repositories: repositories,
            dateRanges: DateRanges(
                now: try day(2026, 11, 28, hour: 15),
                calendar: testCalendar
            ),
            defaults: try freshDefaults()
        )

        // When
        // onViewAppear() keeps listening until cancelled, so it runs in a Task that the test cancels.
        let task: Task<Void, Never> = Task {
            await sut.onViewAppear()
        }
        defer {
            task.cancel()
        }
        try await waitUntil { sut.hasLoaded }

        // Then
        #expect(sut.todayTotal == 10)
        #expect(sut.weekTotal == 15)
        #expect(sut.monthTotal == 35)
        #expect(sut.recent.days.first?.expenses.count == 1)
        #expect(sut.bars.count == 30)
        #expect(sut.currentBarTotal == 10)
    }

    @Test
    func onViewAppear_updatesHome_whenAnExpenseIsSaved() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let sut: HomeViewModel = makeSUT(
            repositories: repositories,
            dateRanges: DateRanges(),
            defaults: try freshDefaults()
        )
        // onViewAppear() keeps listening until cancelled, so it runs in a Task that the test cancels.
        let task: Task<Void, Never> = Task {
            await sut.onViewAppear()
        }
        defer {
            task.cancel()
        }
        try await waitUntil { sut.hasLoaded }
        try #require(sut.todayTotal == 0)

        // When
        try await save(12, on: .now, in: repositories)

        // Then
        try await waitUntil { sut.todayTotal == 12 }
        #expect(sut.recent.days.first?.expenses.count == 1)
    }

    @Test
    func onViewAppear_movesHomeToToday_whenTheDayChanges() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let yesterday: Date = try #require(Calendar.current.date(byAdding: .day, value: -1, to: .now))
        try await save(10, on: yesterday, in: repositories)
        try await save(4, on: .now, in: repositories)
        let sut: HomeViewModel = makeSUT(
            repositories: repositories,
            dateRanges: DateRanges(now: yesterday),
            defaults: try freshDefaults()
        )
        // onViewAppear() keeps listening until cancelled, so it runs in a Task that the test cancels.
        let task: Task<Void, Never> = Task {
            await sut.onViewAppear()
        }
        defer {
            task.cancel()
        }
        try await waitUntil { sut.hasLoaded }
        try #require(sut.todayTotal == 10)

        // When
        notificationCenter.post(name: .NSCalendarDayChanged, object: nil)

        // Then
        try await waitUntil { sut.todayTotal == 4 }
        #expect(Calendar.current.isDateInToday(sut.dateRanges.now))
    }

    @Test
    func range_isMonth_byDefault() async throws {
        // When
        let sut: HomeViewModel = makeSUT(
            repositories: try await Repositories.inMemory(),
            dateRanges: try saturday(),
            defaults: try freshDefaults()
        )

        // Then
        #expect(sut.range == .month)
    }

    @Test
    func range_isRestoredFromDefaults() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let defaults: UserDefaults = try freshDefaults()
        let previous: HomeViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday(),
            defaults: defaults
        )
        previous.onUserDidSelectRange(.year)

        // When
        let sut: HomeViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday(),
            defaults: defaults
        )

        // Then
        #expect(sut.range == .year)
    }

    @Test
    func onViewAppear_showsTwelveBars_whenRangeIsYear() async throws {
        // Given
        let sut: HomeViewModel = makeSUT(
            repositories: try await Repositories.inMemory(),
            dateRanges: try saturday(),
            defaults: try freshDefaults()
        )
        sut.onUserDidSelectRange(.year)

        // When
        // onViewAppear() keeps listening until cancelled, so it runs in a Task that the test cancels.
        let task: Task<Void, Never> = Task {
            await sut.onViewAppear()
        }
        defer {
            task.cancel()
        }
        try await waitUntil { sut.hasLoaded }

        // Then
        #expect(sut.bars.count == 12)
    }

    @Test
    func onViewAppear_countsOlderExpensesAsHistory() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let sut: HomeViewModel = makeSUT(
            repositories: repositories,
            dateRanges: DateRanges(
                now: try day(2026, 11, 28, hour: 15),
                calendar: testCalendar
            ),
            defaults: try freshDefaults()
        )
        // onViewAppear() keeps listening until cancelled, so it runs in a Task that the test cancels.
        let task: Task<Void, Never> = Task {
            await sut.onViewAppear()
        }
        defer {
            task.cancel()
        }
        try await waitUntil { sut.hasLoaded }
        try #require(!sut.hasAnyExpenses)

        // When
        try await save(30, on: try day(2026, 9, 3), in: repositories)

        // Then
        try await waitUntil { sut.hasAnyExpenses }
        #expect(sut.recent.isEmpty)
        #expect(sut.monthTotal == 0)
    }

    // MARK: - Helpers

    private let notificationCenter: NotificationCenter = NotificationCenter()

    private func makeSUT(
        repositories: Repositories,
        dateRanges: DateRanges,
        defaults: UserDefaults
    ) -> HomeViewModel {
        HomeViewModel(
            repositories: repositories,
            dateRanges: dateRanges,
            currencyCode: "USD",
            defaults: defaults,
            notificationCenter: notificationCenter
        )
    }

    private func saturday() throws -> DateRanges {
        DateRanges(
            now: try day(2026, 11, 28),
            calendar: testCalendar
        )
    }

    private func freshDefaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: UUID().uuidString))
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

    private func waitUntil(_ condition: () -> Bool) async throws {
        for _ in 0..<200 {
            if condition() {
                return
            }
            try await Task.sleep(for: .milliseconds(10))
        }
        Issue.record("Timed out waiting for the view model")
    }
}
