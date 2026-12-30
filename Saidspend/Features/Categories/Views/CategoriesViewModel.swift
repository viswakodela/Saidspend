import CoreVoice
import Foundation
import OSLog
import SaidspendRepository
import SaidspendShared

// Every category with what was spent in it this month, up to today.
@Observable
final class CategoriesViewModel {
    struct Deletion: Equatable {
        let category: ExpenseCategory
        let expenseCount: Int
    }

    // MARK: - State

    private(set) var dateRanges: DateRanges
    private(set) var builtIn: [CategoryTotal] = []
    /// The categories the user created, oldest first.
    private(set) var yours: [CategoryTotal] = []
    private(set) var hasLoaded: Bool = false
    var isCreatingCategory: Bool = false
    /// The category open in the edit sheet.
    var categoryToEdit: ExpenseCategory?

    /// True while the alert that asks before deleting is showing.
    var isConfirmingDelete: Bool = false
    var isShowingDeleteError: Bool = false
    /// The category the alert asks about, with how many expenses would move to Other.
    private(set) var deletion: Deletion?

    let currencyCode: String

    /// The model only sorts expenses that are spoken, so its note needs voice to be on and ready.
    var showsModelNote: Bool {
        voiceInputSetting.isOn && modelAvailability.current == .available
    }

    // MARK: - Dependencies

    private let repositories: Repositories
    private let voiceInputSetting: VoiceInputSetting
    private let notificationCenter: NotificationCenter
    private let modelAvailability: any LanguageModelAvailability

    @ObservationIgnored private var storeChanges: AsyncStream<Set<StoreChange>>?
    @ObservationIgnored private var dayChanges: NotificationCenter.Notifications?

    // MARK: - Constants

    private static let logger: Logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "Saidspend",
        category: "Categories"
    )

    // MARK: - Init

    init(
        repositories: Repositories,
        dateRanges: DateRanges = DateRanges(),
        currencyCode: String = Locale.current.currency?.identifier ?? "USD",
        defaults: UserDefaults = .standard,
        notificationCenter: NotificationCenter = .default,
        modelAvailability: any LanguageModelAvailability = SystemLanguageModelAvailability()
    ) {
        self.repositories = repositories
        self.dateRanges = dateRanges
        self.currencyCode = currencyCode
        voiceInputSetting = VoiceInputSetting(defaults: defaults)
        self.notificationCenter = notificationCenter
        self.modelAvailability = modelAvailability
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

    func onUserDidTapNewCategory() {
        isCreatingCategory = true
    }

    func onUserDidTapCategory(_ category: ExpenseCategory) {
        guard !category.isBuiltIn else {
            return
        }
        categoryToEdit = category
    }

    /// Counts the category's expenses, then asks.
    func onUserDidTapDelete(_ category: ExpenseCategory) async {
        do {
            deletion = Deletion(
                category: category,
                expenseCount: try await repositories.categories.expenseCount(inCategory: category.id)
            )
            isConfirmingDelete = true
        } catch {
            Self.logger.error("The category's expenses couldn't be counted: \(error)")
            isShowingDeleteError = true
        }
    }

    /// The list reloads by itself once the category is gone.
    func onUserDidConfirmDelete(_ deletion: Deletion) async {
        do {
            try await repositories.categories.deleteCategory(deletion.category.id)
        } catch {
            Self.logger.error("The category couldn't be deleted: \(error)")
            isShowingDeleteError = true
        }
    }

    // MARK: - Category form

    /// The form's view model, for a new category or to change one of your own.
    func makeCategoryFormViewModel(editing category: ExpenseCategory? = nil) -> CategoryFormViewModel {
        CategoryFormViewModel(repositories: repositories, category: category)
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
            let categories: [ExpenseCategory] = try await repositories.categories.categories()
            let totalsThisMonth: [CategoryTotal] = try await repositories.expenses.categoryTotals(
                in: dateRanges.soFar(dateRanges.thisMonth),
                currencyCode: currencyCode
            )
            // The store leaves out categories with no expenses, so those get a zero here.
            let totals: [CategoryTotal] = categories.map { category in
                totalsThisMonth.first { $0.category.id == category.id } ?? CategoryTotal(
                    category: category,
                    total: 0,
                    count: 0
                )
            }
            builtIn = totals.filter(\.category.isBuiltIn)
            yours = totals.filter { !$0.category.isBuiltIn }
            hasLoaded = true
        } catch {
            Self.logger.error("Categories couldn't load: \(error)")
        }
    }
}
