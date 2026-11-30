import Foundation
import SaidspendRepository

// Home's state. Its dependencies come in through init; all but the store
// default to the device's values, so tests only pass what they pin.
@Observable
final class HomeViewModel {
    var range: ChartRange {
        didSet {
            defaults.set(range.rawValue, forKey: Self.rangeKey)
        }
    }

    private(set) var periods: HomePeriods
    private(set) var todayTotal: Decimal = 0
    private(set) var weekTotal: Decimal = 0
    private(set) var monthTotal: Decimal = 0
    private(set) var bars: [SpendingBar] = []
    private(set) var recent = RecentExpenses.empty
    private(set) var hasLoaded = false
    private(set) var hasAnyExpenses = false

    let currencyCode: String

    private let repositories: Repositories
    private let defaults: UserDefaults
    private let notificationCenter: NotificationCenter

    private static let rangeKey = "home.chartRange"

    init(
        repositories: Repositories,
        periods: HomePeriods = HomePeriods(),
        currencyCode: String = Locale.current.currency?.identifier ?? "USD",
        defaults: UserDefaults = .standard,
        notificationCenter: NotificationCenter = .default
    ) {
        self.repositories = repositories
        self.periods = periods
        self.currencyCode = currencyCode
        self.defaults = defaults
        self.notificationCenter = notificationCenter
        range = defaults.string(forKey: Self.rangeKey).flatMap(ChartRange.init(rawValue:)) ?? .month
    }

    var currentBarTotal: Decimal {
        bars.first(where: \.isCurrent)?.total ?? 0
    }

    // The view's only entry point, called from `.task(id: viewModel.range)`.
    // Loads once, then keeps Home current until the task is cancelled: a task
    // group runs two loops side by side, one reloading on every store change
    // and one moving to the new day when the system posts that the calendar
    // day changed (at midnight, or on waking if midnight passed while asleep).
    // Changing the range cancels the task and SwiftUI starts it again.
    func onViewAppear() async {
        let changes = repositories.changes.changes()
        let dayChanges = notificationCenter.notifications(named: .NSCalendarDayChanged)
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
        let periods = periods
        let range = range
        let expenses = repositories.expenses
        let code = currencyCode
        do {
            async let anyExpenses = expenses.hasExpenses()
            async let recentFetch = expenses.expenses(in: RecentExpenses.interval(for: periods))
            async let week = expenses.dailyTotals(in: periods.week, currencyCode: code)
            async let month = expenses.dailyTotals(in: periods.month, currencyCode: code)
            async let chart = expenses.dailyTotals(in: periods.interval(for: range), currencyCode: code)

            let recentExpenses = try await recentFetch
            let hasAnyExpenses = try await anyExpenses
            let weekTotals = try await week
            let monthTotals = try await month
            let chartTotals = try await chart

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
