import Foundation
import OSLog
import SaidspendRepository
import SwiftUI

// This month's expenses by day, and every expense dated after today.
@Observable
final class AllExpensesViewModel {
    // MARK: - State

    private(set) var dateRanges: DateRanges
    private(set) var days: [ExpenseDay] = []
    private(set) var total: Decimal = 0
    private(set) var otherCurrencies: [String: Decimal] = [:]
    private(set) var upcoming: UpcomingExpenses = UpcomingExpenses.empty
    private(set) var hasLoaded: Bool = false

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

    @ObservationIgnored private var storeChanges: AsyncStream<Set<StoreChange>>?
    @ObservationIgnored private var dayChanges: NotificationCenter.Notifications?

    // MARK: - Constants

    private static let logger: Logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "Saidspend",
        category: "AllExpenses"
    )

    // MARK: - Init

    init(
        repositories: Repositories,
        dateRanges: DateRanges = DateRanges(),
        currencyCode: String = Locale.current.currency?.identifier ?? "USD",
        notificationCenter: NotificationCenter = .default
    ) {
        self.repositories = repositories
        self.dateRanges = dateRanges
        self.currencyCode = currencyCode
        self.notificationCenter = notificationCenter
    }

    // MARK: - Entry point

    /// Loads the screen once. It starts listening first, so a change made while it loads
    /// waits for `reloadOnChanges()`.
    func onViewAppear() async {
        storeChanges = await repositories.changes.changes()
        dayChanges = notificationCenter.notifications(named: .NSCalendarDayChanged)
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

    private func reload() async {
        let dateRanges: DateRanges = dateRanges
        let expenses: any ExpenseRepository = repositories.expenses
        let datesAfterToday: DateInterval = UpcomingExpenses.datesAfterToday(for: dateRanges)
        do {
            async let thisMonthFetch: [Expense] = expenses.expenses(in: dateRanges.soFar(dateRanges.thisMonth))
            async let upcomingFetch: [Expense] = expenses.expenses(in: datesAfterToday)
            let thisMonth: [Expense] = try await thisMonthFetch
            let laterExpenses: [Expense] = try await upcomingFetch

            // The first load just appears. Later changes animate, such as a deleted row closing up.
            withAnimation(hasLoaded ? .default : nil) {
                days = thisMonth.groupedByDay(calendar: dateRanges.calendar, currencyCode: currencyCode)
                (total, otherCurrencies) = thisMonth.totals(currencyCode: currencyCode)
                upcoming = UpcomingExpenses.make(
                    from: laterExpenses,
                    datedIn: datesAfterToday,
                    currencyCode: currencyCode
                )
                hasLoaded = true
            }
        } catch {
            Self.logger.error("All expenses couldn't load: \(error)")
        }
    }
}
