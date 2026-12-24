import Foundation
import SaidspendRepository
import Testing
@testable import Saidspend

// A private NotificationCenter stands in for the system's, so tests can post
// the day-change notification themselves. A ManualClock stands in for the real one, so the
// pause before a search takes no time.
@MainActor
@Suite("All expenses view model", .tags(.allExpenses))
struct AllExpensesViewModelTests {
    // MARK: - Loading

    @Test
    func onViewAppear_showsThisMonthByDay_newestFirst() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(10, on: try day(2026, 11, 28), in: repositories)
        try await save(5, on: try day(2026, 11, 24), in: repositories)
        try await save(20, on: try day(2026, 11, 1), in: repositories)
        try await save(99, on: try day(2026, 10, 31), in: repositories)
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.days.map(\.total) == [10, 5, 20])
        #expect(sut.total == 35)
        #expect(sut.hasLoaded)
    }

    @Test
    func onViewAppear_showsEveryLaterExpenseInUpcoming_soonestFirst() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(10, on: try day(2026, 11, 28), in: repositories)
        try await save(300, on: try day(2027, 11, 15), in: repositories)
        try await save(65, on: try day(2026, 12, 15), in: repositories)
        try await save(1200, on: try day(2026, 11, 30), in: repositories)
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.upcoming.expenses.map(\.amount) == [1200, 65, 300])
        #expect(sut.upcoming.total == 1565)
        #expect(sut.days.count == 1)
        #expect(sut.total == 10)
    }

    @Test
    func onViewAppear_keepsOtherCurrenciesOutOfTheTotal() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(64, on: try day(2026, 11, 24), in: repositories)
        try await save(
            12,
            on: try day(2026, 11, 24),
            currencyCode: "EUR",
            in: repositories
        )
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.total == 64)
        #expect(sut.otherCurrencies == ["EUR": 12])
    }

    @Test
    func onViewAppear_showsNoDays_whenThisMonthHasNone() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(99, on: try day(2026, 10, 31), in: repositories)
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.days.isEmpty)
        #expect(sut.upcoming.isEmpty)
        #expect(sut.total == 0)
        #expect(sut.hasLoaded)
    }

    // MARK: - Search

    @Test
    func onUserDidChangeSearchText_showsMatchesFromAllMonths() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(
            5,
            on: try day(2026, 11, 28),
            title: "Coffee",
            in: repositories
        )
        try await save(
            18,
            on: try day(2026, 11, 28),
            title: "Taxi",
            in: repositories
        )
        try await save(
            4,
            on: try day(2025, 3, 2),
            title: "Iced coffee",
            in: repositories
        )
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )
        await sut.onViewAppear()

        // When
        await search(for: "coffee", in: sut)

        // Then
        #expect(sut.days.map(\.total) == [5, 4])
        #expect(sut.total == 9)
        #expect(sut.isShowingSearchResults)
    }

    @Test
    func onUserDidChangeSearchText_keepsLaterMatchesInUpcoming() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(
            1200,
            on: try day(2026, 10, 30),
            title: "Rent",
            in: repositories
        )
        try await save(
            1300,
            on: try day(2026, 11, 30),
            title: "Rent",
            in: repositories
        )
        try await save(
            65,
            on: try day(2026, 12, 15),
            title: "Phone bill",
            in: repositories
        )
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )
        await sut.onViewAppear()

        // When
        await search(for: "rent", in: sut)

        // Then
        #expect(sut.upcoming.expenses.map(\.amount) == [1300])
        #expect(sut.total == 1200)
    }

    @Test
    func onUserDidChangeSearchText_hasNoResults_whenNothingMatches() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(
            5,
            on: try day(2026, 11, 28),
            title: "Coffee",
            in: repositories
        )
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )
        await sut.onViewAppear()

        // When
        await search(for: "piano", in: sut)

        // Then
        #expect(sut.hasNoSearchResults)
        #expect(sut.shownSearchQuery == "piano")
    }

    @Test
    func onUserDidChangeSearchText_waitsForAPauseInTyping() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )
        await sut.onViewAppear()
        sut.searchText = "coffee"

        // When
        // It waits on the clock, so it runs in a Task that the test cancels.
        let searching: Task<Void, Never> = Task {
            await sut.onUserDidChangeSearchText()
        }
        defer {
            searching.cancel()
        }
        await clock.waitForSleeps(1)

        // Then
        #expect(clock.pendingDeadlines == [.milliseconds(300)])
        #expect(!sut.isShowingSearchResults)
    }

    @Test
    func onUserDidChangeSearchText_doesNotSearch_whenCancelledDuringThePause() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )
        await sut.onViewAppear()
        sut.searchText = "coffee"
        let searching: Task<Void, Never> = Task {
            await sut.onUserDidChangeSearchText()
        }
        await clock.waitForSleeps(1)

        // When
        searching.cancel()
        await searching.value

        // Then
        #expect(!sut.isShowingSearchResults)
    }

    @Test
    func onUserDidChangeSearchText_showsTheMonthAgain_whenTheSearchIsCleared() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(
            5,
            on: try day(2026, 11, 28),
            title: "Coffee",
            in: repositories
        )
        try await save(
            4,
            on: try day(2026, 10, 2),
            title: "Taxi",
            in: repositories
        )
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )
        await sut.onViewAppear()
        await search(for: "taxi", in: sut)
        try #require(sut.total == 4)
        sut.searchText = ""

        // When
        await sut.onUserDidChangeSearchText()

        // Then
        #expect(sut.total == 5)
        #expect(!sut.isShowingSearchResults)
    }

    @Test
    func onUserDidChangeSearchText_keepsTheMonth_whenOnlySpacesAreTyped() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(
            5,
            on: try day(2026, 11, 28),
            title: "Coffee",
            in: repositories
        )
        try await save(
            4,
            on: try day(2026, 10, 2),
            title: "Taxi",
            in: repositories
        )
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )
        await sut.onViewAppear()
        sut.searchText = "  "

        // When
        await sut.onUserDidChangeSearchText()

        // Then
        #expect(sut.total == 5)
        #expect(!sut.isShowingSearchResults)
    }

    // MARK: - Category filter

    @Test
    func onViewAppear_loadsEveryCategory_withNoneSelected() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let allCategories: [ExpenseCategory] = try await repositories.categories.categories()
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.categories == allCategories)
        #expect(sut.selectedCategory == nil)
    }

    @Test
    func onUserDidSelectCategory_showsOnlyThatCategory_inTheMonthAndUpcoming() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let groceries: ExpenseCategory = try await category(.groceries, in: repositories)
        let transport: ExpenseCategory = try await category(.transport, in: repositories)
        try await save(
            64,
            on: try day(2026, 11, 28),
            title: "Market",
            categoryID: groceries.id,
            in: repositories
        )
        try await save(
            18,
            on: try day(2026, 11, 28),
            title: "Taxi",
            categoryID: transport.id,
            in: repositories
        )
        try await save(
            50,
            on: try day(2026, 10, 3),
            title: "Market",
            categoryID: groceries.id,
            in: repositories
        )
        try await save(
            70,
            on: try day(2026, 12, 5),
            title: "Market",
            categoryID: groceries.id,
            in: repositories
        )
        try await save(
            90,
            on: try day(2026, 12, 6),
            title: "Train",
            categoryID: transport.id,
            in: repositories
        )
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )
        await sut.onViewAppear()

        // When
        await sut.onUserDidSelectCategory(groceries.id)

        // Then
        #expect(sut.total == 64)
        #expect(sut.days.map(\.total) == [64])
        #expect(sut.upcoming.expenses.map(\.amount) == [70])
        #expect(sut.shownCategory == groceries)
    }

    @Test
    func onUserDidSelectCategory_narrowsDownTheSearch() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let groceries: ExpenseCategory = try await category(.groceries, in: repositories)
        let transport: ExpenseCategory = try await category(.transport, in: repositories)
        try await save(
            64,
            on: try day(2026, 11, 28),
            title: "Airport snacks",
            categoryID: groceries.id,
            in: repositories
        )
        try await save(
            18,
            on: try day(2026, 11, 28),
            title: "Airport taxi",
            categoryID: transport.id,
            in: repositories
        )
        try await save(
            9,
            on: try day(2026, 10, 3),
            title: "Airport water",
            categoryID: groceries.id,
            in: repositories
        )
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )
        await sut.onViewAppear()
        await search(for: "airport", in: sut)

        // When
        await sut.onUserDidSelectCategory(groceries.id)

        // Then
        #expect(sut.days.map(\.total) == [64, 9])
        #expect(sut.isShowingSearchResults)
    }

    @Test
    func onUserDidSelectCategory_showsNoDays_whenTheCategoryHasNone() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let groceries: ExpenseCategory = try await category(.groceries, in: repositories)
        let transport: ExpenseCategory = try await category(.transport, in: repositories)
        try await save(
            18,
            on: try day(2026, 11, 28),
            title: "Taxi",
            categoryID: transport.id,
            in: repositories
        )
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )
        await sut.onViewAppear()

        // When
        await sut.onUserDidSelectCategory(groceries.id)

        // Then
        #expect(sut.days.isEmpty)
        #expect(sut.shownCategory == groceries)
        #expect(!sut.hasNoSearchResults)
    }

    @Test
    func onUserDidSelectCategory_showsEverythingAgain_whenAllIsPicked() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let groceries: ExpenseCategory = try await category(.groceries, in: repositories)
        let transport: ExpenseCategory = try await category(.transport, in: repositories)
        try await save(
            64,
            on: try day(2026, 11, 28),
            title: "Market",
            categoryID: groceries.id,
            in: repositories
        )
        try await save(
            18,
            on: try day(2026, 11, 28),
            title: "Taxi",
            categoryID: transport.id,
            in: repositories
        )
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )
        await sut.onViewAppear()
        await sut.onUserDidSelectCategory(groceries.id)
        try #require(sut.total == 64)

        // When
        await sut.onUserDidSelectCategory(nil)

        // Then
        #expect(sut.total == 82)
        #expect(sut.shownCategory == nil)
    }

    // MARK: - Months

    @Test
    func onViewAppear_listsEveryMonthBackToTheOldestExpense_evenWithoutExpenses() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(5, on: try day(2026, 8, 5), in: repositories)
        try await save(7, on: try day(2026, 12, 5), in: repositories)
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )

        // When
        await sut.onViewAppear()

        // Then
        let expected: [Date] = [
            try day(2026, 11, 1, hour: 0),
            try day(2026, 10, 1, hour: 0),
            try day(2026, 9, 1, hour: 0),
            try day(2026, 8, 1, hour: 0),
        ]
        #expect(sut.months == expected)
        #expect(sut.selectedMonth == .month(expected[0]))
    }

    @Test
    func onUserDidSelectMonth_showsNoDays_whenTheMonthHasNone() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(5, on: try day(2026, 8, 5), in: repositories)
        let october: Date = try day(2026, 10, 1, hour: 0)
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )
        await sut.onViewAppear()

        // When
        await sut.onUserDidSelectMonth(.month(october))

        // Then
        #expect(sut.days.isEmpty)
        #expect(sut.total == 0)
        #expect(sut.shownFilter.month == .month(october))
    }

    @Test
    func onUserDidSelectMonth_showsOnlyThatMonth_withoutUpcoming() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(5, on: try day(2026, 10, 3), in: repositories)
        try await save(6, on: try day(2026, 11, 28), in: repositories)
        try await save(7, on: try day(2026, 12, 5), in: repositories)
        let october: Date = try day(2026, 10, 1, hour: 0)
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )
        await sut.onViewAppear()

        // When
        await sut.onUserDidSelectMonth(.month(october))

        // Then
        #expect(sut.total == 5)
        #expect(sut.days.map(\.total) == [5])
        #expect(sut.upcoming.isEmpty)
        #expect(!sut.isShowingThisMonth)
    }

    @Test
    func onUserDidSelectMonth_showsTheNewestMonthAndEveryMonthsTotal_whenAllIsPicked() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(5, on: try day(2026, 10, 3), in: repositories)
        try await save(6, on: try day(2026, 11, 28), in: repositories)
        try await save(7, on: try day(2026, 12, 5), in: repositories)
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )
        await sut.onViewAppear()

        // When
        await sut.onUserDidSelectMonth(.all)

        // Then
        #expect(sut.total == 11)
        #expect(sut.days.map(\.total) == [6])
        #expect(sut.upcoming.total == 7)
    }

    @Test
    func onUserDidSelectMonth_keepsTheCategoryFilter() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let groceries: ExpenseCategory = try await category(.groceries, in: repositories)
        try await save(
            5,
            on: try day(2026, 10, 3),
            categoryID: groceries.id,
            in: repositories
        )
        try await save(6, on: try day(2026, 10, 3), in: repositories)
        let october: Date = try day(2026, 10, 1, hour: 0)
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )
        await sut.onViewAppear()
        await sut.onUserDidSelectCategory(groceries.id)

        // When
        await sut.onUserDidSelectMonth(.month(october))

        // Then
        #expect(sut.total == 5)
    }

    @Test
    func onUserDidChangeSearchText_looksThroughAllMonths_whenAPastMonthIsPicked() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(5, on: try day(2026, 10, 3), in: repositories)
        try await save(6, on: try day(2026, 11, 28), in: repositories)
        let october: Date = try day(2026, 10, 1, hour: 0)
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )
        await sut.onViewAppear()
        await sut.onUserDidSelectMonth(.month(october))

        // When
        await search(for: "test", in: sut)

        // Then
        #expect(sut.total == 11)
    }

    // MARK: - Scrolling back through All

    @Test
    func onUserDidScrollToEnd_addsTheNextMonthWithExpenses_andKeepsTheTotal() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(4, on: try day(2026, 7, 3), in: repositories)
        try await save(5, on: try day(2026, 9, 3), in: repositories)
        try await save(6, on: try day(2026, 11, 28), in: repositories)
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )
        await sut.onViewAppear()
        await sut.onUserDidSelectMonth(.all)

        // When
        await sut.onUserDidScrollToEnd()

        // Then
        #expect(sut.days.map(\.total) == [6, 5])
        #expect(sut.total == 15)
        #expect(sut.loadedMonths?.hasMore == true)
        #expect(sut.listUpdateCount == 0)
    }

    @Test
    func onUserDidScrollToEnd_stopsAtTheOldestExpense() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(5, on: try day(2026, 9, 3), in: repositories)
        try await save(6, on: try day(2026, 11, 28), in: repositories)
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )
        await sut.onViewAppear()
        await sut.onUserDidSelectMonth(.all)
        await sut.onUserDidScrollToEnd()

        // When
        await sut.onUserDidScrollToEnd()

        // Then
        #expect(sut.days.map(\.total) == [6, 5])
        #expect(sut.loadedMonths?.hasMore == false)
    }

    @Test
    func onUserDidScrollToEnd_doesNothing_whenOneMonthIsShown() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(5, on: try day(2026, 10, 3), in: repositories)
        try await save(6, on: try day(2026, 11, 28), in: repositories)
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )
        await sut.onViewAppear()

        // When
        await sut.onUserDidScrollToEnd()

        // Then
        #expect(sut.days.map(\.total) == [6])
    }

    @Test
    func onUserDidSelectMonth_keepsOtherCurrenciesOutOfTheTotal_whenAllIsPicked() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(6, on: try day(2026, 11, 28), in: repositories)
        try await save(
            12,
            on: try day(2025, 3, 2),
            currencyCode: "EUR",
            in: repositories
        )
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )
        await sut.onViewAppear()

        // When
        await sut.onUserDidSelectMonth(.all)

        // Then
        #expect(sut.total == 6)
        #expect(sut.otherCurrencies == ["EUR": 12])
    }

    @Test(.timeLimit(.minutes(1)))
    func reloadOnChanges_keepsTheLoadedMonths_whenAnExpenseIsDeletedInAll() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await save(4, on: try day(2026, 7, 3), in: repositories)
        try await save(5, on: try day(2026, 9, 3), in: repositories)
        let coffee: Expense = try await save(6, on: try day(2026, 11, 28), in: repositories)
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )
        await sut.onViewAppear()
        await sut.onUserDidSelectMonth(.all)
        await sut.onUserDidScrollToEnd()
        // reloadOnChanges() runs until cancelled, so it runs in a Task that the test cancels.
        let listening: Task<Void, Never> = Task {
            await sut.reloadOnChanges()
        }
        defer {
            listening.cancel()
        }

        // When
        await sut.onUserDidTapDelete(coffee)

        // Then
        await waitForChange { sut.total == 9 }
        #expect(sut.days.map(\.total) == [5])
        #expect(sut.loadedMonths?.hasMore == true)
    }

    // MARK: - Reloading on changes

    @Test(.timeLimit(.minutes(1)))
    func reloadOnChanges_addsTheExpense_whenOneIsSaved() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: DateRanges()
        )
        await sut.onViewAppear()
        // reloadOnChanges() runs until cancelled, so it runs in a Task that the test cancels.
        let listening: Task<Void, Never> = Task {
            await sut.reloadOnChanges()
        }
        defer {
            listening.cancel()
        }
        try #require(sut.days.isEmpty)

        // When
        try await save(12, on: .now, in: repositories)

        // Then
        await waitForChange { sut.total == 12 }
        #expect(sut.days.count == 1)
    }

    @Test(.timeLimit(.minutes(1)))
    func reloadOnChanges_movesAnUpcomingExpenseToToday_whenItsDayComes() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let yesterday: Date = try #require(Calendar.current.date(byAdding: .day, value: -1, to: .now))
        try await save(4, on: .now, in: repositories)
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: DateRanges(now: yesterday)
        )
        await sut.onViewAppear()
        // reloadOnChanges() runs until cancelled, so it runs in a Task that the test cancels.
        let listening: Task<Void, Never> = Task {
            await sut.reloadOnChanges()
        }
        defer {
            listening.cancel()
        }
        try #require(sut.upcoming.total == 4)

        // When
        notificationCenter.post(name: .NSCalendarDayChanged, object: nil)

        // Then
        await waitForChange { sut.upcoming.isEmpty }
        #expect(sut.total == 4)
    }

    @Test(.timeLimit(.minutes(1)))
    func reloadOnChanges_updatesTheTotals_whenAnExpenseIsDeleted() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let coffee: Expense = try await save(5, on: .now, in: repositories)
        try await save(18, on: .now, in: repositories)
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: DateRanges()
        )
        await sut.onViewAppear()
        // reloadOnChanges() runs until cancelled, so it runs in a Task that the test cancels.
        let listening: Task<Void, Never> = Task {
            await sut.reloadOnChanges()
        }
        defer {
            listening.cancel()
        }
        try #require(sut.total == 23)

        // When
        await sut.onUserDidTapDelete(coffee)

        // Then
        await waitForChange { sut.total == 18 }
        #expect(sut.days.map(\.total) == [18])
        #expect(sut.listUpdateCount == 1)
    }

    @Test(.timeLimit(.minutes(1)))
    func reloadOnChanges_keepsTheSearch_whenAResultIsDeleted() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let coffee: Expense = try await save(
            5,
            on: .now,
            title: "Coffee",
            in: repositories
        )
        try await save(
            3,
            on: .now,
            title: "Coffee beans",
            in: repositories
        )
        try await save(
            18,
            on: .now,
            title: "Taxi",
            in: repositories
        )
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: DateRanges()
        )
        await sut.onViewAppear()
        await search(for: "coffee", in: sut)
        // reloadOnChanges() runs until cancelled, so it runs in a Task that the test cancels.
        let listening: Task<Void, Never> = Task {
            await sut.reloadOnChanges()
        }
        defer {
            listening.cancel()
        }
        try #require(sut.total == 8)

        // When
        await sut.onUserDidTapDelete(coffee)

        // Then
        await waitForChange { sut.total == 3 }
        #expect(sut.isShowingSearchResults)
    }

    @Test(.timeLimit(.minutes(1)))
    func reloadOnChanges_showsAllCategories_whenTheSelectedOneIsDeleted() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let gifts: ExpenseCategory = try await repositories.categories.createCategory(name: "Gifts", symbolName: "gift")
        try await save(
            30,
            on: .now,
            categoryID: gifts.id,
            in: repositories
        )
        try await save(18, on: .now, in: repositories)
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: DateRanges()
        )
        await sut.onViewAppear()
        await sut.onUserDidSelectCategory(gifts.id)
        // reloadOnChanges() runs until cancelled, so it runs in a Task that the test cancels.
        let listening: Task<Void, Never> = Task {
            await sut.reloadOnChanges()
        }
        defer {
            listening.cancel()
        }
        try #require(sut.total == 30)

        // When
        try await repositories.categories.deleteCategory(gifts.id)

        // Then
        await waitForChange { sut.total == 48 }
        #expect(sut.selectedCategoryID == nil)
    }

    @Test(.timeLimit(.minutes(1)))
    func reloadOnChanges_keepsThePickedMonth_whenItsLastExpenseIsDeleted() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let coffee: Expense = try await save(5, on: try day(2026, 10, 3), in: repositories)
        let october: Date = try day(2026, 10, 1, hour: 0)
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )
        await sut.onViewAppear()
        await sut.onUserDidSelectMonth(.month(october))
        // reloadOnChanges() runs until cancelled, so it runs in a Task that the test cancels.
        let listening: Task<Void, Never> = Task {
            await sut.reloadOnChanges()
        }
        defer {
            listening.cancel()
        }
        try #require(sut.total == 5)

        // When
        await sut.onUserDidTapDelete(coffee)

        // Then
        await waitForChange { sut.days.isEmpty }
        #expect(sut.months.contains(october))
        #expect(sut.selectedMonth == .month(october))
    }

    @Test(.timeLimit(.minutes(1)))
    func reloadOnChanges_movesToTheNewMonth_whenThisMonthEnds() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let lastMonth: Date = try #require(Calendar.current.date(byAdding: .month, value: -1, to: .now))
        try await save(4, on: .now, in: repositories)
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: DateRanges(now: lastMonth)
        )
        await sut.onViewAppear()
        // reloadOnChanges() runs until cancelled, so it runs in a Task that the test cancels.
        let listening: Task<Void, Never> = Task {
            await sut.reloadOnChanges()
        }
        defer {
            listening.cancel()
        }

        // When
        notificationCenter.post(name: .NSCalendarDayChanged, object: nil)

        // Then
        await waitForChange { sut.total == 4 }
        #expect(sut.isShowingThisMonth)
        #expect(sut.selectedMonth == .month(DateRanges().thisMonth.start))
    }

    // MARK: - Deleting and Undo

    @Test
    func onUserDidTapDelete_deletesTheExpenseAndOffersUndo() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let coffee: Expense = try await save(5, on: try day(2026, 11, 28), in: repositories)
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )

        // When
        await sut.onUserDidTapDelete(coffee)

        // Then
        #expect(sut.deletedExpense == coffee)
        #expect(try await repositories.expenses.allExpenses().isEmpty)
    }

    @Test
    func onUserDidTapDelete_offersUndoForTheLatest_whenAnotherWasJustDeleted() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let coffee: Expense = try await save(5, on: try day(2026, 11, 28), in: repositories)
        let taxi: Expense = try await save(18, on: try day(2026, 11, 28), in: repositories)
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )
        await sut.onUserDidTapDelete(coffee)

        // When
        await sut.onUserDidTapDelete(taxi)

        // Then
        #expect(sut.deletedExpense == taxi)
        #expect(try await repositories.expenses.allExpenses().isEmpty)
    }

    @Test
    func onUserDidTapDelete_keepsTheExpenseAndShowsAnError_whenDeletingFails() async throws {
        // Given
        let repositories: Repositories = try await makeFailingRepositories(failsToDelete: true)
        let coffee: Expense = try await save(5, on: try day(2026, 11, 28), in: repositories)
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )

        // When
        await sut.onUserDidTapDelete(coffee)

        // Then
        #expect(sut.isShowingDeleteError)
        #expect(sut.deletedExpense == nil)
        #expect(try await repositories.expenses.allExpenses() == [coffee])
    }

    @Test
    func onUserDidUndoDelete_putsTheExpenseBackAndHidesTheMessage() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let coffee: Expense = try await save(5, on: try day(2026, 11, 28), in: repositories)
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )
        await sut.onUserDidTapDelete(coffee)

        // When
        await sut.onUserDidUndoDelete(coffee)

        // Then
        #expect(sut.deletedExpense == nil)
        #expect(try await repositories.expenses.allExpenses() == [coffee])
    }

    @Test
    func onUserDidUndoDelete_keepsTheExpenseForTryingAgain_whenRestoringFails() async throws {
        // Given
        let repositories: Repositories = try await makeFailingRepositories(failsToRestore: true)
        let coffee: Expense = try await save(5, on: try day(2026, 11, 28), in: repositories)
        let sut: AllExpensesViewModel = makeSUT(
            repositories: repositories,
            dateRanges: try saturday()
        )
        await sut.onUserDidTapDelete(coffee)

        // When
        await sut.onUserDidUndoDelete(coffee)

        // Then
        #expect(sut.isShowingUndoError)
        #expect(sut.expenseNotRestored == coffee)
    }

    // MARK: - Helpers

    private let notificationCenter: NotificationCenter = NotificationCenter()
    private let clock: ManualClock = ManualClock()

    // Types the text, then moves the clock past the pause before a search.
    private func search(
        for text: String,
        in sut: AllExpensesViewModel
    ) async {
        sut.searchText = text
        let searching: Task<Void, Never> = Task {
            await sut.onUserDidChangeSearchText()
        }
        await clock.waitForSleeps(1)
        clock.advance(by: .milliseconds(300))
        await searching.value
    }

    private func makeSUT(
        repositories: Repositories,
        dateRanges: DateRanges
    ) -> AllExpensesViewModel {
        AllExpensesViewModel(
            repositories: repositories,
            dateRanges: dateRanges,
            currencyCode: "USD",
            notificationCenter: notificationCenter,
            clock: clock
        )
    }

    // The real store in memory, except that deleting or restoring throws.
    private func makeFailingRepositories(
        failsToDelete: Bool = false,
        failsToRestore: Bool = false
    ) async throws -> Repositories {
        let repositories: Repositories = try await Repositories.inMemory()
        return Repositories(
            expenses: FailingExpenseRepository(
                store: repositories.expenses,
                failsToDelete: failsToDelete,
                failsToRestore: failsToRestore
            ),
            categories: repositories.categories,
            changes: repositories.changes
        )
    }

    // Saturday 28 November 2026.
    private func saturday() throws -> DateRanges {
        DateRanges(
            now: try day(2026, 11, 28, hour: 15),
            calendar: testCalendar
        )
    }

    private func category(
        _ builtIn: BuiltInCategory,
        in repositories: Repositories
    ) async throws -> ExpenseCategory {
        let categories: [ExpenseCategory] = try await repositories.categories.categories()
        return try #require(categories.first { $0.builtIn == builtIn })
    }

    @discardableResult
    private func save(
        _ amount: Decimal,
        on date: Date,
        title: String = "Test",
        currencyCode: String = "USD",
        categoryID: ExpenseCategory.ID? = nil,
        in repositories: Repositories
    ) async throws -> Expense {
        let draft: ExpenseDraft = ExpenseDraft(
            title: title,
            amount: amount,
            currencyCode: currencyCode,
            date: date,
            categoryID: categoryID
        )
        return try await repositories.expenses.save(draft)
    }
}
