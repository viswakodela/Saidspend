import Foundation
import SaidspendRepository

// Home's state. Its dependencies come in through init; all but the store
// default to the device's values, so tests only pass what they pin.
@Observable
final class HomeViewModel {
    private(set) var range: ChartRange {
        didSet {
            defaults.set(range.rawValue, forKey: Self.rangeKey)
        }
    }

    private(set) var periods: HomePeriods
    private(set) var todayTotal: Decimal = 0
    private(set) var weekTotal: Decimal = 0
    private(set) var monthTotal: Decimal = 0
    private(set) var bars: [SpendingBar] = []
    private(set) var recent: RecentExpenses = RecentExpenses.empty
    private(set) var hasLoaded: Bool = false
    private(set) var hasAnyExpenses: Bool = false
    var addExpenseSheet: AddExpenseSheet?

    let currencyCode: String

    private let repositories: Repositories
    private let defaults: UserDefaults
    private let notificationCenter: NotificationCenter
    private let modelAvailability: any LanguageModelAvailability

    private static let rangeKey: String = "home.chartRange"

    init(
        repositories: Repositories,
        periods: HomePeriods = HomePeriods(),
        currencyCode: String = Locale.current.currency?.identifier ?? "USD",
        defaults: UserDefaults = .standard,
        notificationCenter: NotificationCenter = .default,
        modelAvailability: any LanguageModelAvailability = SystemLanguageModelAvailability()
    ) {
        self.repositories = repositories
        self.modelAvailability = modelAvailability
        self.periods = periods
        self.currencyCode = currencyCode
        self.defaults = defaults
        self.notificationCenter = notificationCenter
        range = defaults.string(forKey: Self.rangeKey).flatMap(ChartRange.init(rawValue:)) ?? .month
    }

    var currentBarTotal: Decimal {
        bars.first(where: \.isCurrent)?.total ?? 0
    }

    // Home shows the voice bar beside the manual "+" when the on-device
    // model is ready, and only the full-width "Add expense" button otherwise.
    var isVoiceAvailable: Bool {
        modelAvailability.current == .available
    }

    func onUserDidSelectRange(_ range: ChartRange) {
        self.range = range
    }

    func onUserDidTapAddManually() {
        addExpenseSheet = .manualEntry
    }

    func onUserDidTapSayExpense() {
        addExpenseSheet = .voice
    }

    // The view's only loading entry point, called from `.task(id: viewModel.range)`.
    // Loads once, then keeps Home current until the task is cancelled: a task
    // group runs two loops side by side, one reloading on every store change
    // and one moving to the new day when the system posts that the calendar
    // day changed (at midnight, or on waking if midnight passed while asleep).
    // Changing the range cancels the task and SwiftUI starts it again.
    func onViewAppear() async {
        let changes: AsyncStream<Set<StoreChange>> = await repositories.changes.changes()
        let dayChanges: NotificationCenter.Notifications = notificationCenter.notifications(named: .NSCalendarDayChanged)
        await reload()
        await withDiscardingTaskGroup { group in
            group.addTask {
                for await _ in changes {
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

    // Moves Home to today, keeping the injected calendar.
    private func dayChanged() async {
        periods = HomePeriods(
            now: .now,
            calendar: periods.calendar
        )
        await reload()
    }

    private func reload() async {
        let periods: HomePeriods = periods
        let range: ChartRange = range
        let expenses: any ExpenseRepository = repositories.expenses
        let code: String = currencyCode
        do {
            async let anyExpenses: Bool = expenses.hasExpenses()
            async let recentFetch: [Expense] = expenses.expenses(in: RecentExpenses.interval(for: periods))
            async let week: [DailyTotal] = expenses.dailyTotals(in: periods.week, currencyCode: code)
            async let month: [DailyTotal] = expenses.dailyTotals(in: periods.month, currencyCode: code)
            async let chart: [DailyTotal] = expenses.dailyTotals(in: periods.interval(for: range), currencyCode: code)

            let recentExpenses: [Expense] = try await recentFetch
            let hasAnyExpenses: Bool = try await anyExpenses
            let weekTotals: [DailyTotal] = try await week
            let monthTotals: [DailyTotal] = try await month
            let chartTotals: [DailyTotal] = try await chart

            self.hasAnyExpenses = hasAnyExpenses
            recent = RecentExpenses.make(
                from: recentExpenses,
                periods: periods,
                currencyCode: code
            )
            todayTotal = recentExpenses
                .filter { $0.currencyCode == code && periods.today.contains($0.date) }
                .reduce(Decimal.zero) { $0 + $1.amount }
            weekTotal = weekTotals.reduce(Decimal.zero) { $0 + $1.total }
            monthTotal = monthTotals.reduce(Decimal.zero) { $0 + $1.total }
            bars = SpendingBars.make(
                range: range,
                periods: periods,
                dailyTotals: chartTotals
            )
            hasLoaded = true
        } catch {
            assertionFailure("Home couldn't load: \(error)")
        }
    }
}
