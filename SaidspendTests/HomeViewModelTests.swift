import CoreVoice
import Foundation
import MobileDesignSystem
import SaidspendPreviews
import SaidspendRepository
import SaidspendShared
import SaidspendTestSupport
import Testing
@testable import Saidspend

// A private NotificationCenter stands in for the system's, so tests can post
// the day-change notification themselves.
@MainActor
@Suite("Home view model", .tags(.home))
struct HomeViewModelTests {
    // MARK: - Loading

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
        await sut.onViewAppear()

        // Then
        #expect(sut.todayTotal == 10)
        #expect(sut.weekTotal == 15)
        #expect(sut.monthTotal == 35)
        #expect(sut.recent.days.first?.expenses.count == 1)
        #expect(sut.bars.count == 30)
        #expect(sut.currentBarTotal == 10)
    }

    @Test
    func onViewAppear_countsOlderExpensesAsHistory() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(30, on: try day(2026, 9, 3), in: repositories)
        let sut: HomeViewModel = makeSUT(
            repositories: repositories,
            dateRanges: DateRanges(
                now: try day(2026, 11, 28, hour: 15),
                calendar: testCalendar
            ),
            defaults: try freshDefaults()
        )

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.hasAnyExpenses)
        #expect(sut.recent.isEmpty)
        #expect(sut.monthTotal == 0)
    }

    // MARK: - Recent expenses

    @Test
    func onViewAppear_listsTheWholeMonth_withTheMonthTilesTotal() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(10, on: try day(2026, 11, 28), in: repositories)
        try await save(5, on: try day(2026, 11, 27), in: repositories)
        try await save(6, on: try day(2026, 11, 20), in: repositories)
        try await save(7, on: try day(2026, 11, 12), in: repositories)
        try await save(8, on: try day(2026, 11, 1), in: repositories)
        // Neither last month nor a later day belongs in the list.
        try await save(100, on: try day(2026, 10, 31), in: repositories)
        try await save(1000, on: try day(2026, 11, 30), in: repositories)
        let sut: HomeViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday(),
            defaults: try freshDefaults()
        )

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.recent.days.map(\.total) == [10, 5, 6, 7, 8])
        #expect(sut.recent.scope == .month)
        #expect(sut.recent.total == 36)
        #expect(sut.recent.total == sut.monthTotal)
    }

    // MARK: - See all expenses

    @Test
    func showsSeeAllExpenses_isFalse_whenThreeDaysHaveExpenses() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(10, on: try day(2026, 11, 27), in: repositories)
        try await save(10, on: try day(2026, 11, 26), in: repositories)
        try await save(10, on: try day(2026, 11, 25), in: repositories)
        // Upcoming expenses have their own section, so they don't count.
        try await save(10, on: try day(2026, 12, 15), in: repositories)
        let sut: HomeViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday(),
            defaults: try freshDefaults()
        )

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.showsSeeAllExpenses == false)
    }

    @Test
    func showsSeeAllExpenses_isTrue_whenAFourthDayIsInAnOlderMonth() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(10, on: try day(2026, 11, 27), in: repositories)
        try await save(10, on: try day(2026, 11, 26), in: repositories)
        try await save(10, on: try day(2026, 11, 25), in: repositories)
        try await save(10, on: try day(2026, 9, 3), in: repositories)
        let sut: HomeViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday(),
            defaults: try freshDefaults()
        )

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.showsSeeAllExpenses)
    }

    // MARK: - Later-dated expenses

    @Test
    func onViewAppear_leavesLaterExpensesOutOfTheTiles() async throws {
        // Given
        let sut: HomeViewModel = makeSUT(
            repositories: try await repositoriesWithLaterExpenses(),
            dateRanges: try saturday(),
            defaults: try freshDefaults()
        )

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.todayTotal == 10)
        #expect(sut.weekTotal == 10)
        #expect(sut.monthTotal == 10)
    }

    @Test(arguments: ChartRange.allCases)
    func onViewAppear_leavesLaterExpensesOutOfEveryChart(range: ChartRange) async throws {
        // Given
        let sut: HomeViewModel = makeSUT(
            repositories: try await repositoriesWithLaterExpenses(),
            dateRanges: try saturday(),
            defaults: try freshDefaults()
        )
        sut.onUserDidSelectRange(range)

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.bars.reduce(Decimal.zero) { $0 + $1.amountSpent } == 10)
        #expect(sut.categorySlices.totalSpent == 10)
        #expect(sut.trend.thisWeekMonthOrYearSoFar.last?.runningTotal == 10)
    }

    @Test
    func onViewAppear_listsLaterExpensesAsUpcoming() async throws {
        // Given
        let sut: HomeViewModel = makeSUT(
            repositories: try await repositoriesWithLaterExpenses(),
            dateRanges: try saturday(),
            defaults: try freshDefaults()
        )

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.upcoming.expenses.map(\.amount) == [100, 1000])
        #expect(sut.upcoming.total == 1100)
    }

    // MARK: - Reloading on changes

    @Test(.timeLimit(.minutes(1)))
    func reloadOnChanges_updatesHome_whenAnExpenseIsSaved() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let sut: HomeViewModel = makeSUT(
            repositories: repositories,
            dateRanges: DateRanges(),
            defaults: try freshDefaults()
        )
        await sut.onViewAppear()
        // reloadOnChanges() runs until cancelled, so it runs in a Task that the test cancels.
        let listening: Task<Void, Never> = Task {
            await sut.reloadOnChanges()
        }
        defer {
            listening.cancel()
        }
        try #require(sut.todayTotal == 0)

        // When
        try await save(12, on: .now, in: repositories)

        // Then
        await waitForChange { sut.todayTotal == 12 }
        #expect(sut.recent.days.first?.expenses.count == 1)
    }

    @Test(.timeLimit(.minutes(1)))
    func reloadOnChanges_movesHomeToToday_whenTheDayChanges() async throws {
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
        await sut.onViewAppear()
        // reloadOnChanges() runs until cancelled, so it runs in a Task that the test cancels.
        let listening: Task<Void, Never> = Task {
            await sut.reloadOnChanges()
        }
        defer {
            listening.cancel()
        }
        try #require(sut.todayTotal == 10)

        // When
        notificationCenter.post(name: .NSCalendarDayChanged, object: nil)

        // Then
        await waitForChange { sut.todayTotal == 4 }
        #expect(Calendar.current.isDateInToday(sut.dateRanges.now))
    }

    // MARK: - Deleting and Undo

    @Test(.timeLimit(.minutes(1)))
    func reloadOnChanges_removesTheDay_whenItsOnlyExpenseIsDeleted() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let coffee: Expense = try await save(10, on: try day(2026, 11, 28), in: repositories)
        try await save(5, on: try day(2026, 11, 27), in: repositories)
        try await save(6, on: try day(2026, 11, 26), in: repositories)
        try await save(7, on: try day(2026, 11, 25), in: repositories)
        let sut: HomeViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday(),
            defaults: try freshDefaults()
        )
        await sut.onViewAppear()
        // reloadOnChanges() runs until cancelled, so it runs in a Task that the test cancels.
        let listening: Task<Void, Never> = Task {
            await sut.reloadOnChanges()
        }
        defer {
            listening.cancel()
        }
        try #require(sut.recent.days.map(\.total) == [10, 5, 6, 7])

        // When
        await sut.deletion.onUserDidTapDelete(coffee)

        // Then
        await waitForChange { sut.monthTotal == 18 }
        #expect(sut.recent.days.map(\.total) == [5, 6, 7])
        #expect(sut.todayTotal == 0)
        #expect(sut.currentBarTotal == 0)
        #expect(sut.showsSeeAllExpenses == false)
        #expect(sut.listUpdateCount == 1)
    }

    @Test(.timeLimit(.minutes(1)))
    func reloadOnChanges_emptiesUpcoming_whenItsOnlyExpenseIsDeleted() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let rent: Expense = try await save(1200, on: try day(2026, 11, 30), in: repositories)
        let sut: HomeViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday(),
            defaults: try freshDefaults()
        )
        await sut.onViewAppear()
        // reloadOnChanges() runs until cancelled, so it runs in a Task that the test cancels.
        let listening: Task<Void, Never> = Task {
            await sut.reloadOnChanges()
        }
        defer {
            listening.cancel()
        }
        try #require(sut.upcoming.total == 1200)

        // When
        await sut.deletion.onUserDidTapDelete(rent)

        // Then
        await waitForChange { sut.upcoming.isEmpty }
        #expect(sut.listUpdateCount == 1)
    }

    @Test(.timeLimit(.minutes(1)))
    func reloadOnChanges_putsTheExpenseBack_whenDeletingIsUndone() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let coffee: Expense = try await save(10, on: try day(2026, 11, 28), in: repositories)
        let sut: HomeViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday(),
            defaults: try freshDefaults()
        )
        await sut.deletion.onUserDidTapDelete(coffee)
        await sut.onViewAppear()
        // reloadOnChanges() runs until cancelled, so it runs in a Task that the test cancels.
        let listening: Task<Void, Never> = Task {
            await sut.reloadOnChanges()
        }
        defer {
            listening.cancel()
        }
        try #require(sut.recent.isEmpty)

        // When
        await sut.deletion.onUserDidUndoDelete(.one(coffee))

        // Then
        await waitForChange { sut.todayTotal == 10 }
        #expect(sut.recent.days.first?.expenses == [coffee])
    }

    @Test
    func onUserDidTapSeeAllExpenses_hidesTheUndoMessage() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let coffee: Expense = try await save(10, on: try day(2026, 11, 28), in: repositories)
        let sut: HomeViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday(),
            defaults: try freshDefaults()
        )
        await sut.deletion.onUserDidTapDelete(coffee)
        try #require(sut.deletion.deletedExpense == .one(coffee))

        // When
        sut.onUserDidTapSeeAllExpenses()

        // Then
        #expect(sut.deletion.deletedExpense == nil)
    }

    @Test
    func onViewAppear_offersUndo_afterTheOpenedExpenseIsDeleted() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let opened: Expense = try await save(10, on: try day(2026, 11, 28), in: repositories)
        let sut: HomeViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday(),
            defaults: try freshDefaults()
        )
        await sut.onViewAppear()
        sut.onUserDidTapExpense(opened)
        try await repositories.expenses.delete(opened.id)

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.deletion.deletedExpense == .one(opened))
    }

    // MARK: - Range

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

    // MARK: - Chart type

    @Test
    func chartType_isBars_byDefault() async throws {
        // When
        let sut: HomeViewModel = makeSUT(
            repositories: try await Repositories.inMemory(),
            dateRanges: try saturday(),
            defaults: try freshDefaults()
        )

        // Then
        #expect(sut.chartType == .bars)
    }

    @Test
    func onUserDidSelectChartType_showsTheChosenChartType() async throws {
        // Given
        let sut: HomeViewModel = makeSUT(
            repositories: try await Repositories.inMemory(),
            dateRanges: try saturday(),
            defaults: try freshDefaults()
        )

        // When
        sut.onUserDidSelectChartType(.donut)

        // Then
        #expect(sut.chartType == .donut)
    }

    @Test
    func chartType_isRestoredFromDefaults() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let defaults: UserDefaults = try freshDefaults()
        let sut: HomeViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday(),
            defaults: defaults
        )

       // When
        sut.onUserDidSelectChartType(.donut)

        // Then
        #expect(sut.chartType == .donut)
    }

    // MARK: - Bar chart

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
        await sut.onViewAppear()

        // Then
        #expect(sut.bars.count == 12)
    }

    // MARK: - Donut chart

    @Test
    func onViewAppear_loadsCategorySlicesForTheChosenRange() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(30, on: try day(2026, 11, 3), in: repositories)
        try await save(12, on: try day(2026, 10, 20), in: repositories)
        let sut: HomeViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday(),
            defaults: try freshDefaults()
        )

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.categorySlices.slices.count == 1)
        #expect(sut.categorySlices.totalSpent == 30)
    }

    // MARK: - Trend chart

    @Test
    func onViewAppear_loadsTheTrendForTheChosenRangeAndTheOneBefore() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(30, on: try day(2026, 11, 3), in: repositories)
        try await save(12, on: try day(2026, 10, 20), in: repositories)
        let sut: HomeViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday(),
            defaults: try freshDefaults()
        )

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.trend.thisWeekMonthOrYearSoFar.last?.runningTotal == 30)
        #expect(sut.trend.lastWeekMonthOrYear.last?.runningTotal == 12)
    }

    // MARK: - Scrolling

    @Test
    func onUserDidScroll_hidesTheBars_whenMovingDownTheList() async throws {
        // Given
        let sut: HomeViewModel = makeSUT(
            repositories: try await Repositories.inMemory(),
            dateRanges: try saturday(),
            defaults: try freshDefaults()
        )

        // When
        sut.onUserDidScroll(to: ScrollDistance(current: 100, end: 500))

        // Then
        #expect(sut.areBarsHidden)
    }

    // MARK: - Voice input

    @Test
    func voiceAvailability_isUnavailable_whenVoiceInputIsOff() async throws {
        // Given
        let defaults: UserDefaults = try freshDefaults()
        VoiceInputSetting(defaults: defaults).isOn = false

        // When
        let sut: HomeViewModel = makeSUT(
            repositories: try await Repositories.inMemory(),
            dateRanges: try saturday(),
            defaults: defaults
        )

        // Then
        #expect(sut.voiceAvailability == .unavailable)
    }

    @Test(arguments: [true, false])
    func onViewAppear_showsTheMicOnlyWhenVoiceInputIsOn_afterSettings(isOn: Bool) async throws {
        // Given
        let defaults: UserDefaults = try freshDefaults()
        let voiceInputSetting: VoiceInputSetting = VoiceInputSetting(defaults: defaults)
        voiceInputSetting.isOn = !isOn
        let sut: HomeViewModel = makeSUT(
            repositories: try await Repositories.inMemory(),
            dateRanges: try saturday(),
            defaults: defaults
        )
        voiceInputSetting.isOn = isOn

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.voiceAvailability == (isOn ? .available : .unavailable))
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
            notificationCenter: notificationCenter,
            modelAvailability: FixedAvailability(current: .available)
        )
    }

    private func saturday() throws -> DateRanges {
        DateRanges(
            now: try day(2026, 11, 28),
            calendar: testCalendar
        )
    }

    // One expense today, Saturday 28 November, then one later this week, this month and this year.
    private func repositoriesWithLaterExpenses() async throws -> Repositories {
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(10, on: try day(2026, 11, 28), in: repositories)
        try await save(100, on: try day(2026, 11, 29), in: repositories)
        try await save(1000, on: try day(2026, 11, 30), in: repositories)
        try await save(10000, on: try day(2026, 12, 15), in: repositories)
        return repositories
    }

    private func freshDefaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: UUID().uuidString))
    }

    @discardableResult
    private func save(
        _ amount: Decimal,
        on date: Date,
        in repositories: Repositories
    ) async throws -> Expense {
        let draft: ExpenseDraft = ExpenseDraft(
            title: "Test",
            amount: amount,
            currencyCode: "USD",
            date: date
        )
        return try await repositories.expenses.save(draft)
    }
}
