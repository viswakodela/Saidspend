import CoreNavigation
import CoreVoice
import Foundation
import SaidspendModels
import SaidspendRepository
import SaidspendShared

// Home's state. Its dependencies come in through init; all but the store
// default to the device's values, so tests only pass what they pin.
@Observable
final class HomeViewModel {
    private(set) var range: ChartRange {
        didSet {
            defaults.set(range.rawValue, forKey: Self.rangeKey)
        }
    }

    private(set) var chartType: ChartType {
        didSet {
            defaults.set(chartType.rawValue, forKey: Self.chartTypeKey)
        }
    }

    private(set) var dateRanges: DateRanges
    private(set) var todayTotal: Decimal = 0
    private(set) var weekTotal: Decimal = 0
    private(set) var monthTotal: Decimal = 0
    private(set) var bars: [BarChartData.Bar] = []
    private(set) var categorySlices: CategorySlices = CategorySlices(categoryTotals: [])
    private(set) var trend: SpendingTrend = SpendingTrend.empty
    private(set) var recent: RecentExpenses = RecentExpenses.empty
    private(set) var upcoming: UpcomingExpenses = UpcomingExpenses.empty
    private(set) var hasLoaded: Bool = false
    /// Goes up when the lists already on screen change, such as after a delete. Not for the first
    /// load or a new chart range.
    private(set) var listUpdateCount: Int = 0
    private(set) var hasAnyExpenses: Bool = false
    private(set) var showsSeeAllExpenses: Bool = false
    private(set) var areBarsHidden: Bool = false
    private(set) var isVoiceInputOn: Bool

    let deletion: ExpenseDeletionState
    let currencyCode: String

    private let repositories: Repositories
    private let defaults: UserDefaults
    private let voiceInputSetting: VoiceInputSetting
    private let notificationCenter: NotificationCenter
    private let modelAvailability: any LanguageModelAvailability

    @ObservationIgnored private var storeChanges: AsyncStream<Set<StoreChange>>?
    @ObservationIgnored private var dayChanges: NotificationCenter.Notifications?
    // Not observed: it changes on every frame of a scroll, and Home only redraws for `areBarsHidden`.
    @ObservationIgnored private var scrollAwayBars: ScrollAwayBars = ScrollAwayBars()

    private static let rangeKey: String = "home.chartRange"
    private static let chartTypeKey: String = "home.chartType"
    /// "See all expenses" shows once more days than this, in any month, have expenses.
    /// It doesn't limit the list.
    private static let mostDaysWithoutSeeAllExpenses: Int = 3

    init(
        repositories: Repositories,
        dateRanges: DateRanges = DateRanges(),
        currencyCode: String = Locale.current.currency?.identifier ?? "USD",
        defaults: UserDefaults = .standard,
        notificationCenter: NotificationCenter = .default,
        modelAvailability: any LanguageModelAvailability = SystemLanguageModelAvailability()
    ) {
        let voiceInputSetting: VoiceInputSetting = VoiceInputSetting(defaults: defaults)
        self.voiceInputSetting = voiceInputSetting
        isVoiceInputOn = voiceInputSetting.isOn
        self.repositories = repositories
        deletion = ExpenseDeletionState(expenses: repositories.expenses)
        self.modelAvailability = modelAvailability
        self.dateRanges = dateRanges
        self.currencyCode = currencyCode
        self.defaults = defaults
        self.notificationCenter = notificationCenter
        range = defaults.string(forKey: Self.rangeKey).flatMap(ChartRange.init(rawValue:)) ?? .month
        chartType = defaults.string(forKey: Self.chartTypeKey).flatMap(ChartType.init(rawValue:)) ?? .bars
    }

    var currentBarTotal: Decimal {
        bars.first(where: \.isTodayOrThisMonth)?.amountSpent ?? 0
    }

    // Home shows the voice bar beside the manual "+", dimmed while voice isn't ready,
    // and only the full-width "Add expense" button when voice can't work here or is turned off.
    var voiceAvailability: VoiceAvailability {
        guard isVoiceInputOn else {
            return .unavailable
        }
        return modelAvailability.current
    }

    func onUserDidSelectChartType(_ chartType: ChartType) {
        self.chartType = chartType
    }

    func onUserDidSelectRange(_ range: ChartRange) {
        self.range = range
    }

    func onUserDidScroll(
        to position: CGFloat,
        end: CGFloat
    ) {
        scrollAwayBars.scroll(to: position, end: end)
        guard areBarsHidden != scrollAwayBars.areHidden else {
            return
        }
        areBarsHidden = scrollAwayBars.areHidden
    }

    func onUserDidTapAddManually(router: Router) {
        router.addExpenseSheet = .manualEntry
    }

    func onUserDidTapSayExpense(router: Router) {
        router.addExpenseSheet = voiceAvailability == .available ? .voice : .voiceNotReady
    }

    // Leaves the Undo message behind, so it isn't back on Home after All expenses.
    func onUserDidTapSeeAllExpenses() {
        deletion.onUserDidLeaveList(for: nil)
    }

    // Leaves the Undo message behind, so it isn't back on Home after Settings.
    func onUserDidTapSettings() {
        deletion.onUserDidLeaveList(for: nil)
    }

    // Leaves the Undo message behind, so it isn't back on Home after the expense.
    func onUserDidTapExpense(_ expense: Expense) {
        deletion.onUserDidLeaveList(for: expense)
    }

    /// Loads Home once, then returns. Called first from `.task(id: viewModel.range)`.
    ///
    /// It starts listening for store and day changes before loading, so a change
    /// made while (or right after) it loads isn't missed: it waits in line until
    /// `reloadOnChanges()` picks it up.
    ///
    /// It also runs when the user comes back from Settings, where voice can be turned off.
    func onViewAppear() async {
        isVoiceInputOn = voiceInputSetting.isOn
        await deletion.onListAppear()
        storeChanges = await repositories.changes.changes()
        dayChanges = notificationCenter.notifications(named: .NSCalendarDayChanged)
        await reload()
    }

    /// Reloads Home whenever an expense is saved, changed or deleted, and moves it
    /// to the new day at midnight (or on waking, if midnight passed while asleep).
    /// Runs until the screen goes away and SwiftUI cancels its task. Call it after
    /// `onViewAppear()`, which starts the listening it relies on.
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

    // Moves Home to today, keeping the injected calendar.
    private func dayChanged() async {
        dateRanges = DateRanges(
            now: .now,
            calendar: dateRanges.calendar
        )
        await reload()
    }

    private func reload() async {
        let dateRanges: DateRanges = dateRanges
        let range: ChartRange = range
        let expenses: any ExpenseRepository = repositories.expenses
        let currencyCode: String = currencyCode
        let thisWeekMonthOrYearSoFar: DateInterval = dateRanges.soFar(dateRanges.thisWeekMonthOrYear(for: range))
        let lastWeekMonthOrYear: DateInterval = dateRanges.lastWeekMonthOrYear(for: range)
        do {
            async let hasAnyExpensesFetch: Bool = expenses.hasExpenses()
            async let showsSeeAllExpensesFetch: Bool = expenses.hasExpenses(
                onMoreThan: Self.mostDaysWithoutSeeAllExpenses,
                daysBefore: dateRanges.today.end
            )
            async let recentExpensesFetch: [Expense] = expenses.expenses(in: RecentExpenses.datesTheListCanShow(for: dateRanges))
            async let upcomingExpensesFetch: [Expense] = expenses.expenses(in: UpcomingExpenses.datesTheListCanShow(for: dateRanges))
            async let thisWeekDailyTotalsFetch: [DailyTotal] = expenses.dailyTotals(in: dateRanges.soFar(dateRanges.thisWeek), currencyCode: currencyCode)
            async let thisMonthDailyTotalsFetch: [DailyTotal] = expenses.dailyTotals(in: dateRanges.soFar(dateRanges.thisMonth), currencyCode: currencyCode)
            async let thisWeekMonthOrYearDailyTotalsFetch: [DailyTotal] = expenses.dailyTotals(in: thisWeekMonthOrYearSoFar, currencyCode: currencyCode)
            async let lastWeekMonthOrYearDailyTotalsFetch: [DailyTotal] = expenses.dailyTotals(in: lastWeekMonthOrYear, currencyCode: currencyCode)
            async let thisWeekMonthOrYearCategoryTotalsFetch: [CategoryTotal] = expenses.categoryTotals(in: thisWeekMonthOrYearSoFar, currencyCode: currencyCode)

            let hasAnyExpenses: Bool = try await hasAnyExpensesFetch
            let showsSeeAllExpenses: Bool = try await showsSeeAllExpensesFetch
            let recentExpenses: [Expense] = try await recentExpensesFetch
            let upcomingExpenses: [Expense] = try await upcomingExpensesFetch
            let thisWeekDailyTotals: [DailyTotal] = try await thisWeekDailyTotalsFetch
            let thisMonthDailyTotals: [DailyTotal] = try await thisMonthDailyTotalsFetch
            let thisWeekMonthOrYearDailyTotals: [DailyTotal] = try await thisWeekMonthOrYearDailyTotalsFetch
            let lastWeekMonthOrYearDailyTotals: [DailyTotal] = try await lastWeekMonthOrYearDailyTotalsFetch
            let thisWeekMonthOrYearCategoryTotals: [CategoryTotal] = try await thisWeekMonthOrYearCategoryTotalsFetch

            let recent: RecentExpenses = RecentExpenses.make(
                from: recentExpenses,
                dateRanges: dateRanges,
                currencyCode: currencyCode
            )
            let upcoming: UpcomingExpenses = UpcomingExpenses.make(
                from: upcomingExpenses,
                dateRanges: dateRanges,
                currencyCode: currencyCode
            )
            if hasLoaded, recent != self.recent || upcoming != self.upcoming {
                listUpdateCount += 1
            }

            self.hasAnyExpenses = hasAnyExpenses
            self.showsSeeAllExpenses = showsSeeAllExpenses
            self.recent = recent
            self.upcoming = upcoming
            todayTotal = recentExpenses
                .filter { $0.currencyCode == currencyCode && dateRanges.today.contains($0.date) }
                .reduce(Decimal.zero) { $0 + $1.amount }
            weekTotal = thisWeekDailyTotals.reduce(Decimal.zero) { $0 + $1.total }
            monthTotal = thisMonthDailyTotals.reduce(Decimal.zero) { $0 + $1.total }
            bars = BarChartData.bars(
                for: range,
                dateRanges: dateRanges,
                dailyTotals: thisWeekMonthOrYearDailyTotals
            )
            categorySlices = CategorySlices(categoryTotals: thisWeekMonthOrYearCategoryTotals)
            trend = SpendingTrend(
                for: range,
                dateRanges: dateRanges,
                thisWeekMonthOrYearDailyTotals: thisWeekMonthOrYearDailyTotals,
                lastWeekMonthOrYearDailyTotals: lastWeekMonthOrYearDailyTotals
            )
            hasLoaded = true
        } catch {
            assertionFailure("Home couldn't load: \(error)")
        }
    }
}
