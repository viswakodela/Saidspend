import Foundation
import OSLog
import SaidspendModels
import SaidspendRepository
import SaidspendShared

// Every expense that still repeats, with its next one.
@Observable
final class RepeatingExpensesViewModel {
    // MARK: - State

    private(set) var dateRanges: DateRanges
    /// Soonest first.
    private(set) var repeatingExpenses: [UpcomingRepeatingExpense] = []
    private(set) var hasLoaded: Bool = false

    /// True while the alert that asks before stopping is showing.
    var isConfirmingStop: Bool = false
    var isShowingStopError: Bool = false
    /// The one the alert asks about.
    private(set) var expenseToStop: RepeatingExpense?

    /// Shows Undo here for an expense deleted on the screen a row opens.
    let deletion: ExpenseDeletionState

    var isEmpty: Bool {
        hasLoaded && repeatingExpenses.isEmpty
    }

    // MARK: - Dependencies

    private let repositories: Repositories
    private let notificationCenter: NotificationCenter

    @ObservationIgnored private var storeChanges: AsyncStream<Set<StoreChange>>?
    @ObservationIgnored private var dayChanges: NotificationCenter.Notifications?

    // MARK: - Constants

    private static let logger: Logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "Saidspend",
        category: "RepeatingExpenses"
    )

    // MARK: - Init

    init(
        repositories: Repositories,
        dateRanges: DateRanges = DateRanges(),
        notificationCenter: NotificationCenter = .default
    ) {
        self.repositories = repositories
        self.dateRanges = dateRanges
        self.notificationCenter = notificationCenter
        deletion = ExpenseDeletionState(expenses: repositories.expenses)
    }

    // MARK: - Entry point

    /// Loads the screen once. It starts listening first, so a change made while it loads
    /// waits for `reloadOnChanges()`.
    func onViewAppear() async {
        await deletion.onListAppear()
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

    func onUserDidTapExpense(_ expense: Expense) {
        deletion.onUserDidLeaveList(for: expense)
    }

    func onUserDidTapStop(_ repeatingExpense: RepeatingExpense) {
        expenseToStop = repeatingExpense
        isConfirmingStop = true
    }

    /// The list reloads by itself once it has stopped.
    func onUserDidConfirmStop(_ repeatingExpense: RepeatingExpense) async {
        do {
            try await repositories.expenses.stopRepeating(repeatingExpense.id)
        } catch {
            Self.logger.error("The repeating expense couldn't be stopped: \(error)")
            isShowingStopError = true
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
        do {
            repeatingExpenses = try await repositories.expenses.repeatingExpenses(asOf: dateRanges.now)
            hasLoaded = true
        } catch {
            Self.logger.error("The repeating expenses couldn't load: \(error)")
        }
    }
}
