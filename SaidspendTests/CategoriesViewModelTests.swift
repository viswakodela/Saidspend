import CoreVoice
import Foundation
import SaidspendPreviews
import SaidspendRepository
import SaidspendShared
import SaidspendTestSupport
import Testing
@testable import Saidspend

// The tests that react to a change run reloadOnChanges() in a Task they cancel, because it
// listens until then. waitForChange wakes when the view model's state changes.
@MainActor
@Suite("Categories view model", .tags(.categories))
struct CategoriesViewModelTests {
    // MARK: - List

    @Test
    func onViewAppear_showsBuiltInCategoriesWithZero_whenNothingWasSpent() async throws {
        // Given
        let sut: CategoriesViewModel = try makeSUT(repositories: try await Repositories.inMemory())

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.builtIn.map(\.category.builtIn) == BuiltInCategory.allCases)
        #expect(sut.builtIn.allSatisfy { $0.total == 0 })
        #expect(sut.yours.isEmpty)
        #expect(sut.hasLoaded)
    }

    @Test
    func onViewAppear_showsYourOwnCategoriesApart() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await repositories.categories.createCategory(name: "Coffee", symbolName: "cup.and.saucer")
        try await repositories.categories.createCategory(name: "Pets", symbolName: "pawprint")
        let sut: CategoriesViewModel = try makeSUT(repositories: repositories)

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.yours.map(\.category.name) == ["Coffee", "Pets"])
        #expect(sut.builtIn.count == BuiltInCategory.allCases.count)
    }

    // MARK: - Totals

    @Test
    func onViewAppear_addsUpThisMonthUpToToday() async throws {
        // Given: today is November 28.
        let repositories: Repositories = try await Repositories.inMemory()
        let pets: ExpenseCategory = try await repositories.categories.createCategory(name: "Pets", symbolName: "pawprint")
        try await save(10, on: try day(2026, 11, 1), category: pets, in: repositories)
        try await save(5, on: try day(2026, 11, 28), category: pets, in: repositories)
        try await save(100, on: try day(2026, 10, 31), category: pets, in: repositories)
        try await save(1000, on: try day(2026, 11, 29), category: pets, in: repositories)
        let sut: CategoriesViewModel = try makeSUT(repositories: repositories)

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.yours.map(\.total) == [15])
    }

    @Test
    func onViewAppear_leavesOutOtherCurrencies() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let pets: ExpenseCategory = try await repositories.categories.createCategory(name: "Pets", symbolName: "pawprint")
        try await save(10, on: try day(2026, 11, 28), category: pets, in: repositories)
        try await save(
            7,
            on: try day(2026, 11, 28),
            category: pets,
            currencyCode: "EUR",
            in: repositories
        )
        let sut: CategoriesViewModel = try makeSUT(repositories: repositories)

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.yours.map(\.total) == [10])
    }

    // MARK: - Changes

    @Test(.timeLimit(.minutes(1)))
    func reloadOnChanges_showsANewCategory() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let sut: CategoriesViewModel = try makeSUT(repositories: repositories)
        await sut.onViewAppear()
        let listening: Task<Void, Never> = Task {
            await sut.reloadOnChanges()
        }
        defer {
            listening.cancel()
        }

        // When
        try await repositories.categories.createCategory(name: "Gym", symbolName: "dumbbell")

        // Then
        await waitForChange { sut.yours.map(\.category.name) == ["Gym"] }
    }

    @Test(.timeLimit(.minutes(1)))
    func reloadOnChanges_movesToToday_whenTheDayChanges() async throws {
        // Given
        let sut: CategoriesViewModel = try makeSUT(repositories: try await Repositories.inMemory())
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

    // MARK: - New category

    @Test
    func onUserDidTapNewCategory_opensTheSheet() async throws {
        // Given
        let sut: CategoriesViewModel = try makeSUT(repositories: try await Repositories.inMemory())

        // When
        sut.onUserDidTapNewCategory()

        // Then
        #expect(sut.isCreatingCategory)
    }

    @Test
    func makeCategoryFormViewModel_savesANewCategoryInTheSameStore() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let sut: CategoriesViewModel = try makeSUT(repositories: repositories)
        let form: CategoryFormViewModel = sut.makeCategoryFormViewModel()
        form.name = "Gym"

        // When
        let gym: ExpenseCategory = try #require(await form.onUserDidTapSave())

        // Then
        #expect(!form.isEditing)
        #expect(try await repositories.categories.categories().contains { $0.id == gym.id })
    }

    // MARK: - Editing

    @Test
    func onUserDidTapCategory_opensYourOwn() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let pets: ExpenseCategory = try await repositories.categories.createCategory(name: "Pets", symbolName: "pawprint")
        let sut: CategoriesViewModel = try makeSUT(repositories: repositories)

        // When
        sut.onUserDidTapCategory(pets)

        // Then
        #expect(sut.categoryToEdit == pets)
    }

    @Test
    func onUserDidTapCategory_doesNothing_whenBuiltIn() async throws {
        // Given
        let sut: CategoriesViewModel = try makeSUT(repositories: try await Repositories.inMemory())
        await sut.onViewAppear()
        let travel: ExpenseCategory = try #require(sut.builtIn.first { $0.category.builtIn == .travel }?.category)

        // When
        sut.onUserDidTapCategory(travel)

        // Then
        #expect(sut.categoryToEdit == nil)
    }

    @Test
    func makeCategoryFormViewModel_startsWithTheCategoryBeingEdited() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let pets: ExpenseCategory = try await repositories.categories.createCategory(name: "Pets", symbolName: "pawprint")
        let sut: CategoriesViewModel = try makeSUT(repositories: repositories)

        // When
        let form: CategoryFormViewModel = sut.makeCategoryFormViewModel(editing: pets)

        // Then
        #expect(form.isEditing)
        #expect(form.name == "Pets")
        #expect(form.symbol == .pawPrint)
    }

    // MARK: - Deleting

    @Test
    func onUserDidTapDelete_asksWithTheNumberOfExpensesOfAnyMonth() async throws {
        // Given: today is November 28.
        let repositories: Repositories = try await Repositories.inMemory()
        let pets: ExpenseCategory = try await repositories.categories.createCategory(name: "Pets", symbolName: "pawprint")
        try await save(10, on: try day(2026, 11, 1), category: pets, in: repositories)
        try await save(5, on: try day(2026, 3, 9), category: pets, in: repositories)
        let sut: CategoriesViewModel = try makeSUT(repositories: repositories)
        await sut.onViewAppear()

        // When
        await sut.onUserDidTapDelete(pets)

        // Then
        #expect(sut.isConfirmingDelete)
        #expect(sut.deletion == CategoriesViewModel.Deletion(category: pets, expenseCount: 2))
        #expect(try await repositories.categories.categories().contains(pets))
    }

    @Test
    func onUserDidConfirmDelete_deletesTheCategoryAndMovesItsExpenses() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let pets: ExpenseCategory = try await repositories.categories.createCategory(name: "Pets", symbolName: "pawprint")
        try await save(10, on: try day(2026, 11, 1), category: pets, in: repositories)
        let sut: CategoriesViewModel = try makeSUT(repositories: repositories)
        await sut.onUserDidTapDelete(pets)
        let deletion: CategoriesViewModel.Deletion = try #require(sut.deletion)

        // When
        await sut.onUserDidConfirmDelete(deletion)

        // Then
        #expect(try await !repositories.categories.categories().contains(pets))
        #expect(try await repositories.expenses.allExpenses().map(\.category.isOther) == [true])
        #expect(!sut.isShowingDeleteError)
    }

    @Test
    func onUserDidConfirmDelete_showsAnError_whenTheStoreRefuses() async throws {
        // Given: the category is deleted somewhere else while the alert is open.
        let repositories: Repositories = try await Repositories.inMemory()
        let pets: ExpenseCategory = try await repositories.categories.createCategory(name: "Pets", symbolName: "pawprint")
        let sut: CategoriesViewModel = try makeSUT(repositories: repositories)
        await sut.onUserDidTapDelete(pets)
        let deletion: CategoriesViewModel.Deletion = try #require(sut.deletion)
        try await repositories.categories.deleteCategory(pets.id)

        // When
        await sut.onUserDidConfirmDelete(deletion)

        // Then
        #expect(sut.isShowingDeleteError)
    }

    // MARK: - Note about the model

    @Test(arguments: [
        (VoiceAvailability.available, true),
        (VoiceAvailability.notReady, false),
        (VoiceAvailability.unavailable, false),
    ])
    func showsModelNote_onlyWhereVoiceWorks(availability: VoiceAvailability, isShown: Bool) async throws {
        // When
        let sut: CategoriesViewModel = try makeSUT(
            repositories: try await Repositories.inMemory(),
            availability: availability
        )

        // Then
        #expect(sut.showsModelNote == isShown)
    }

    @Test
    func showsModelNote_isFalse_whenVoiceInputIsOff() async throws {
        // Given
        let defaults: UserDefaults = try freshDefaults()
        VoiceInputSetting(defaults: defaults).isOn = false

        // When
        let sut: CategoriesViewModel = try makeSUT(
            repositories: try await Repositories.inMemory(),
            defaults: defaults
        )

        // Then
        #expect(!sut.showsModelNote)
    }

    // MARK: - Helpers

    // The test's own center, so a posted day change reaches no other test.
    private let notificationCenter: NotificationCenter = NotificationCenter()

    private func makeSUT(
        repositories: Repositories,
        defaults: UserDefaults? = nil,
        availability: VoiceAvailability = .available
    ) throws -> CategoriesViewModel {
        CategoriesViewModel(
            repositories: repositories,
            dateRanges: DateRanges(now: try day(2026, 11, 28), calendar: testCalendar),
            currencyCode: "USD",
            defaults: try defaults ?? freshDefaults(),
            notificationCenter: notificationCenter,
            modelAvailability: FixedAvailability(current: availability)
        )
    }

    private func freshDefaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: UUID().uuidString))
    }

    private func save(
        _ amount: Decimal,
        on date: Date,
        category: ExpenseCategory,
        currencyCode: String = "USD",
        in repositories: Repositories
    ) async throws {
        try await repositories.expenses.save(
            ExpenseDraft(
                title: "Lunch",
                amount: amount,
                currencyCode: currencyCode,
                date: date,
                categoryID: category.id
            )
        )
    }
}
