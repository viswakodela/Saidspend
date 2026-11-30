import Foundation
import SaidspendRepository
import Testing
@testable import Saidspend

// Drives HomeViewModel only through onViewAppear(), the way HomeContentView
// does: each test starts it in a Task, waits for the published state to
// settle, then cancels the Task. A private NotificationCenter stands in for
// the system's, so tests can post the day-change notification themselves.
@MainActor
@Suite("Home view model", .tags(.home))
struct HomeViewModelTests {
    private let notificationCenter: NotificationCenter = NotificationCenter()

    private func makeViewModel(
        repositories: Repositories,
        periods: HomePeriods,
        defaults: UserDefaults
    ) -> HomeViewModel {
        HomeViewModel(
            repositories: repositories,
            periods: periods,
            currencyCode: "USD",
            defaults: defaults,
            notificationCenter: notificationCenter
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

    @Test func appearingAddsUpTodayWeekAndMonth() async throws {
        let repositories: Repositories = try await Repositories.inMemory()
        // Saturday 28 November 2026; the test calendar's week starts Monday the 23rd.
        try await save(10, on: try day(2026, 11, 28), in: repositories)
        try await save(5, on: try day(2026, 11, 24), in: repositories)
        try await save(20, on: try day(2026, 11, 2), in: repositories)
        try await save(99, on: try day(2026, 10, 31), in: repositories)

        let viewModel: HomeViewModel = makeViewModel(
            repositories: repositories,
            periods: HomePeriods(
                now: try day(2026, 11, 28, hour: 15),
                calendar: testCalendar
            ),
            defaults: try freshDefaults()
        )
        let task: Task<Void, Never> = Task {
            await viewModel.onViewAppear()
        }
        defer {
            task.cancel()
        }
        try await waitUntil { viewModel.hasLoaded }

        #expect(viewModel.todayTotal == 10)
        #expect(viewModel.weekTotal == 15)
        #expect(viewModel.monthTotal == 35)
        #expect(viewModel.recent.days.first?.expenses.count == 1)
        #expect(viewModel.bars.count == 30)
        #expect(viewModel.currentBarTotal == 10)
    }

    @Test func savingAnExpenseUpdatesHome() async throws {
        let repositories: Repositories = try await Repositories.inMemory()
        let viewModel: HomeViewModel = makeViewModel(
            repositories: repositories,
            periods: HomePeriods(),
            defaults: try freshDefaults()
        )
        let task: Task<Void, Never> = Task {
            await viewModel.onViewAppear()
        }
        defer {
            task.cancel()
        }
        try await waitUntil { viewModel.hasLoaded }
        #expect(viewModel.todayTotal == 0)

        try await save(12, on: .now, in: repositories)

        try await waitUntil { viewModel.todayTotal == 12 }
        #expect(viewModel.recent.days.first?.expenses.count == 1)
    }

    @Test func dayChangeMovesHomeToToday() async throws {
        let repositories: Repositories = try await Repositories.inMemory()
        let yesterday: Date = try #require(Calendar.current.date(byAdding: .day, value: -1, to: .now))
        try await save(10, on: yesterday, in: repositories)
        try await save(4, on: .now, in: repositories)

        let viewModel: HomeViewModel = makeViewModel(
            repositories: repositories,
            periods: HomePeriods(now: yesterday),
            defaults: try freshDefaults()
        )
        let task: Task<Void, Never> = Task {
            await viewModel.onViewAppear()
        }
        defer {
            task.cancel()
        }
        try await waitUntil { viewModel.hasLoaded }
        #expect(viewModel.todayTotal == 10)

        notificationCenter.post(name: .NSCalendarDayChanged, object: nil)

        try await waitUntil { viewModel.todayTotal == 4 }
        #expect(Calendar.current.isDateInToday(viewModel.periods.now))
    }

    @Test func rangeIsRememberedInDefaults() async throws {
        let repositories: Repositories = try await Repositories.inMemory()
        let defaults: UserDefaults = try freshDefaults()
        let periods: HomePeriods = HomePeriods(
            now: try day(2026, 11, 28),
            calendar: testCalendar
        )

        let first: HomeViewModel = makeViewModel(
            repositories: repositories,
            periods: periods,
            defaults: defaults
        )
        #expect(first.range == .month)
        first.range = .year

        let second: HomeViewModel = makeViewModel(
            repositories: repositories,
            periods: periods,
            defaults: defaults
        )
        #expect(second.range == .year)

        let task: Task<Void, Never> = Task {
            await second.onViewAppear()
        }
        defer {
            task.cancel()
        }
        try await waitUntil { second.hasLoaded }
        #expect(second.bars.count == 12)
    }

    @Test func olderExpensesCountAsHistory() async throws {
        let repositories: Repositories = try await Repositories.inMemory()
        let viewModel: HomeViewModel = makeViewModel(
            repositories: repositories,
            periods: HomePeriods(
                now: try day(2026, 11, 28, hour: 15),
                calendar: testCalendar
            ),
            defaults: try freshDefaults()
        )
        let task: Task<Void, Never> = Task {
            await viewModel.onViewAppear()
        }
        defer {
            task.cancel()
        }
        try await waitUntil { viewModel.hasLoaded }
        #expect(!viewModel.hasAnyExpenses)

        try await save(30, on: try day(2026, 9, 3), in: repositories)

        try await waitUntil { viewModel.hasAnyExpenses }
        #expect(viewModel.recent.isEmpty)
        #expect(viewModel.monthTotal == 0)
    }
}
