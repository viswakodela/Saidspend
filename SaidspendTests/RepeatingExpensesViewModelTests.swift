import Foundation
import SaidspendModels
import SaidspendPreviews
import SaidspendRepository
import SaidspendShared
import SaidspendTestSupport
import Testing
@testable import Saidspend

// The store works out what's upcoming from the real date, so these use dates around today.
// The tests that react to a change run reloadOnChanges() in a Task they cancel, because it
// listens until then. waitForChange wakes when the view model's state changes.
@MainActor
@Suite("Repeating expenses view model", .tags(.repeating))
struct RepeatingExpensesViewModelTests {
    // MARK: - List

    @Test
    func onViewAppear_isEmpty_whenNothingRepeats() async throws {
        // Given
        let sut: RepeatingExpensesViewModel = makeSUT(repositories: try await Repositories.inMemory())

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.isEmpty)
    }

    @Test
    func isEmpty_isFalse_beforeLoading() async throws {
        // When
        let sut: RepeatingExpensesViewModel = makeSUT(repositories: try await Repositories.inMemory())

        // Then
        #expect(!sut.isEmpty)
    }

    @Test
    func onViewAppear_listsTheSoonestFirst() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await saveMonthly("Rent", nextInDays: 9, in: repositories)
        try await saveMonthly("Gym", nextInDays: 2, in: repositories)
        let sut: RepeatingExpensesViewModel = makeSUT(repositories: repositories)

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.repeatingExpenses.map(\.repeatingExpense.title) == ["Gym", "Rent"])
        #expect(!sut.isEmpty)
    }

    // MARK: - Stopping

    @Test
    func onUserDidTapStop_asksFirst() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await saveMonthly("Rent", nextInDays: 9, in: repositories)
        let sut: RepeatingExpensesViewModel = makeSUT(repositories: repositories)
        await sut.onViewAppear()
        let rent: RepeatingExpense = try #require(sut.repeatingExpenses.first?.repeatingExpense)

        // When
        sut.onUserDidTapStop(rent)

        // Then
        #expect(sut.isConfirmingStop)
        #expect(sut.expenseToStop == rent)
        #expect(try await repositories.expenses.repeatingExpense(id: rent.id) != nil)
    }

    @Test(.timeLimit(.minutes(1)))
    func onUserDidConfirmStop_takesItOffTheList() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await saveMonthly("Rent", nextInDays: 9, in: repositories)
        try await saveMonthly("Gym", nextInDays: 2, in: repositories)
        let sut: RepeatingExpensesViewModel = makeSUT(repositories: repositories)
        await sut.onViewAppear()
        let gym: RepeatingExpense = try #require(sut.repeatingExpenses.first?.repeatingExpense)
        let listening: Task<Void, Never> = Task {
            await sut.reloadOnChanges()
        }
        defer {
            listening.cancel()
        }

        // When
        await sut.onUserDidConfirmStop(gym)

        // Then
        await waitForChange { sut.repeatingExpenses.map(\.repeatingExpense.title) == ["Rent"] }
        #expect(!sut.isShowingStopError)
    }

    @Test
    func onUserDidConfirmStop_showsAnError_whenTheStoreFails() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await saveMonthly("Rent", nextInDays: 9, in: repositories)
        let sut: RepeatingExpensesViewModel = makeSUT(
            repositories: Repositories(
                expenses: FailingExpenseRepository(store: repositories.expenses, failsToStopRepeating: true),
                categories: repositories.categories,
                changes: repositories.changes
            )
        )
        await sut.onViewAppear()
        let rent: RepeatingExpense = try #require(sut.repeatingExpenses.first?.repeatingExpense)

        // When
        await sut.onUserDidConfirmStop(rent)

        // Then
        #expect(sut.isShowingStopError)
        #expect(sut.repeatingExpenses.count == 1)
    }

    @Test
    func onViewAppear_offersUndo_afterTheOpenedExpenseIsDeleted() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await saveMonthly("Rent", nextInDays: 9, in: repositories)
        let opened: Expense = try #require(try await repositories.expenses.allExpenses().first)
        let sut: RepeatingExpensesViewModel = makeSUT(repositories: repositories)
        await sut.onViewAppear()
        sut.onUserDidTapExpense(opened)
        try await repositories.expenses.delete(opened.id)

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.deletion.deletedExpense == .one(opened))
    }

    // MARK: - Changes

    @Test(.timeLimit(.minutes(1)))
    func reloadOnChanges_movesToToday_whenTheDayChanges() async throws {
        // Given
        let sut: RepeatingExpensesViewModel = makeSUT(
            repositories: try await Repositories.inMemory(),
            dateRanges: DateRanges(now: try day(2026, 11, 28), calendar: testCalendar)
        )
        await sut.onViewAppear()
        let listening: Task<Void, Never> = Task {
            await sut.reloadOnChanges()
        }
        defer {
            listening.cancel()
        }

        // When
        notificationCenter.post(name: .NSCalendarDayChanged, object: nil)

        // Then
        await waitForChange { Calendar.current.isDateInToday(sut.dateRanges.now) }
    }

    // MARK: - Helpers

    // The test's own center, so a posted day change reaches no other test.
    private let notificationCenter: NotificationCenter = NotificationCenter()

    private func makeSUT(
        repositories: Repositories,
        dateRanges: DateRanges = DateRanges()
    ) -> RepeatingExpensesViewModel {
        RepeatingExpensesViewModel(
            repositories: repositories,
            dateRanges: dateRanges,
            notificationCenter: notificationCenter
        )
    }

    // Its first date is the next one, so nothing is added for the past.
    private func saveMonthly(
        _ title: String,
        nextInDays count: Int,
        in repositories: Repositories
    ) async throws {
        try await repositories.expenses.save(
            ExpenseDraft(
                title: title,
                amount: 45,
                date: try #require(Calendar.current.date(byAdding: .day, value: count, to: .now)),
                repeatSchedule: RepeatSchedule(frequency: .everyMonth)
            )
        )
    }
}
