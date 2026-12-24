import Foundation
import OSLog
import SaidspendRepository
import SwiftUI

// This month's expenses by day, and every expense dated after today.
// While searching, the matches from all months. A category filter narrows down both.
@Observable
final class AllExpensesViewModel {
    // MARK: - State

    private(set) var dateRanges: DateRanges
    private(set) var days: [ExpenseDay] = []
    private(set) var total: Decimal = 0
    private(set) var otherCurrencies: [String: Decimal] = [:]
    private(set) var upcoming: UpcomingExpenses = UpcomingExpenses.empty
    private(set) var hasLoaded: Bool = false

    /// What's typed in the search bar.
    var searchText: String = ""
    private(set) var categories: [ExpenseCategory] = []
    /// The category picked in the filter menu, or nil for all of them.
    private(set) var selectedCategoryID: ExpenseCategory.ID?
    /// What the list shows now. It changes only once the results are in, so the screen never
    /// says "No Results" while they load.
    private(set) var shownFilter: ExpenseFilter = ExpenseFilter()

    var shownSearchQuery: String {
        shownFilter.searchQuery
    }

    var selectedCategory: ExpenseCategory? {
        category(id: selectedCategoryID)
    }

    var shownCategory: ExpenseCategory? {
        category(id: shownFilter.categoryID)
    }

    var isShowingSearchResults: Bool {
        !shownSearchQuery.isEmpty
    }

    var hasNoSearchResults: Bool {
        isShowingSearchResults && days.isEmpty && upcoming.isEmpty
    }

    /// The last deleted expense, while the message offers to undo it.
    var deletedExpense: Expense?
    var isShowingDeleteError: Bool = false
    var isShowingUndoError: Bool = false
    /// The expense Undo couldn't bring back, for trying again.
    private(set) var expenseNotRestored: Expense?

    let currencyCode: String

    // MARK: - Dependencies

    private let repositories: Repositories
    private let notificationCenter: NotificationCenter
    // The pause before searching waits on this clock, so tests can move time by hand.
    private let clock: any Clock<Duration>

    @ObservationIgnored private var storeChanges: AsyncStream<Set<StoreChange>>?
    @ObservationIgnored private var dayChanges: NotificationCenter.Notifications?

    // MARK: - Constants

    private static let pauseBeforeSearching: Duration = .milliseconds(300)

    private static let logger: Logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "Saidspend",
        category: "AllExpenses"
    )

    // MARK: - Init

    init(
        repositories: Repositories,
        dateRanges: DateRanges = DateRanges(),
        currencyCode: String = Locale.current.currency?.identifier ?? "USD",
        notificationCenter: NotificationCenter = .default,
        clock: any Clock<Duration> = ContinuousClock()
    ) {
        self.repositories = repositories
        self.dateRanges = dateRanges
        self.currencyCode = currencyCode
        self.notificationCenter = notificationCenter
        self.clock = clock
    }

    // MARK: - Entry point

    /// Loads the screen once. It starts listening first, so a change made while it loads
    /// waits for `reloadOnChanges()`.
    func onViewAppear() async {
        storeChanges = await repositories.changes.changes()
        dayChanges = notificationCenter.notifications(named: .NSCalendarDayChanged)
        await loadCategories()
        await reload()
    }

    /// Reloads on every saved change and at midnight, until the screen goes away.
    func reloadOnChanges() async {
        guard let storeChanges, let dayChanges else {
            return
        }
        await withDiscardingTaskGroup { group in
            group.addTask {
                for await _ in storeChanges {
                    await self.loadCategories()
                    await self.reload()
                }
            }
            group.addTask {
                for await _ in dayChanges {
                    await self.dayChanged()
                }
            }
        }
    }

    // MARK: - User actions

    /// Searches once typing pauses. The view cancels this and calls it again on every letter.
    /// Clearing the search shows the month right away.
    func onUserDidChangeSearchText() async {
        guard searchQuery != shownSearchQuery else {
            return
        }
        if !searchQuery.isEmpty {
            do {
                try await clock.sleep(for: Self.pauseBeforeSearching)
            } catch {
                return
            }
        }
        await reload()
    }

    /// Pass nil to show all categories.
    func onUserDidSelectCategory(_ categoryID: ExpenseCategory.ID?) async {
        selectedCategoryID = categoryID
        await reload()
    }

    func onUserDidTapDelete(_ expense: Expense) async {
        do {
            deletedExpense = try await repositories.expenses.delete(expense.id)
        } catch {
            Self.logger.error("The expense couldn't be deleted: \(error)")
            isShowingDeleteError = true
        }
    }

    func onUserDidUndoDelete(_ expense: Expense) async {
        deletedExpense = nil
        do {
            try await repositories.expenses.restore(expense)
        } catch {
            Self.logger.error("The deleted expense couldn't be restored: \(error)")
            expenseNotRestored = expense
            isShowingUndoError = true
        }
    }

    // MARK: - Day changes

    private func dayChanged() async {
        dateRanges = DateRanges(
            now: .now,
            calendar: dateRanges.calendar
        )
        await reload()
    }

    // MARK: - Loading

    private func category(id: ExpenseCategory.ID?) -> ExpenseCategory? {
        categories.first { $0.id == id }
    }

    private var searchQuery: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// What the user has picked and typed. The list catches up with it once `reload()` is done.
    private var chosenFilter: ExpenseFilter {
        ExpenseFilter(searchQuery: searchQuery, categoryID: selectedCategoryID)
    }

    private func loadCategories() async {
        do {
            categories = try await repositories.categories.categories()
            // A deleted category can't be shown, so the filter goes back to all of them.
            if selectedCategory == nil {
                selectedCategoryID = nil
            }
        } catch {
            Self.logger.error("The categories couldn't load: \(error)")
        }
    }

    private func reload() async {
        let dateRanges: DateRanges = dateRanges
        let filter: ExpenseFilter = chosenFilter
        do {
            let expenses: [Expense] = try await expensesToShow(matching: filter, dateRanges: dateRanges)
            // Skips results for a search or category that was changed while they loaded.
            guard filter == chosenFilter || filter == shownFilter else {
                return
            }
            let datesAfterToday: DateInterval = UpcomingExpenses.datesAfterToday(for: dateRanges)
            let upToToday: [Expense] = expenses.filter { $0.date < datesAfterToday.start }

            // The first load and new results just appear. Later changes animate, such as
            // a deleted row closing up.
            withAnimation(hasLoaded && filter == shownFilter ? .default : nil) {
                days = upToToday.groupedByDay(calendar: dateRanges.calendar, currencyCode: currencyCode)
                (total, otherCurrencies) = upToToday.totals(currencyCode: currencyCode)
                upcoming = UpcomingExpenses.make(
                    from: expenses,
                    datedIn: datesAfterToday,
                    currencyCode: currencyCode
                )
                shownFilter = filter
                hasLoaded = true
            }
        } catch {
            Self.logger.error("All expenses couldn't load: \(error)")
        }
    }

    /// This month's expenses and every later one, or the matches from all months while searching.
    /// Only the filter's category, when it has one.
    private func expensesToShow(
        matching filter: ExpenseFilter,
        dateRanges: DateRanges
    ) async throws -> [Expense] {
        let expenses: any ExpenseRepository = repositories.expenses
        guard filter.searchQuery.isEmpty else {
            return try await expenses.search(
                filter.searchQuery,
                in: nil,
                categoryID: filter.categoryID
            )
        }
        async let thisMonth: [Expense] = expenses.search(
            "",
            in: dateRanges.soFar(dateRanges.thisMonth),
            categoryID: filter.categoryID
        )
        async let later: [Expense] = expenses.search(
            "",
            in: UpcomingExpenses.datesAfterToday(for: dateRanges),
            categoryID: filter.categoryID
        )
        return try await thisMonth + later
    }
}
