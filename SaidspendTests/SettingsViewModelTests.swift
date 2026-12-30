import CoreVoice
import Foundation
import SaidspendPreviews
import SaidspendRepository
import SaidspendShared
import Testing
@testable import Saidspend

@MainActor
@Suite("Settings view model", .tags(.settings))
struct SettingsViewModelTests {
    // MARK: - Voice input

    @Test
    func voiceInput_isOn_byDefault() async throws {
        // When
        let sut: SettingsViewModel = try await makeSUT(defaults: try freshDefaults())

        // Then
        #expect(sut.isVoiceInputOn)
    }

    @Test
    func onUserDidTurnVoiceInput_turnsItOff() async throws {
        // Given
        let sut: SettingsViewModel = try await makeSUT(defaults: try freshDefaults())

        // When
        sut.onUserDidTurnVoiceInput(on: false)

        // Then
        #expect(!sut.isVoiceInputOn)
    }

    @Test
    func voiceInput_isRestoredFromDefaults() async throws {
        // Given
        let defaults: UserDefaults = try freshDefaults()
        let previous: SettingsViewModel = try await makeSUT(defaults: defaults)
        previous.onUserDidTurnVoiceInput(on: false)

        // When
        let sut: SettingsViewModel = try await makeSUT(defaults: defaults)

        // Then
        #expect(!sut.isVoiceInputOn)
    }

    // MARK: - Apple Intelligence

    @Test(arguments: [VoiceAvailability.available, .notReady, .unavailable])
    func voiceAvailability_isTheModels_whenVoiceInputIsOff(availability: VoiceAvailability) async throws {
        // Given
        let sut: SettingsViewModel = try await makeSUT(
            defaults: try freshDefaults(),
            availability: availability
        )

        // When
        sut.onUserDidTurnVoiceInput(on: false)

        // Then
        #expect(sut.voiceAvailability == availability)
    }

    // MARK: - Categories

    @Test
    func onViewAppear_countsTheCategories() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await repositories.categories.createCategory(name: "Pets", symbolName: "pawprint")
        let sut: SettingsViewModel = try await makeSUT(
            repositories: repositories,
            defaults: try freshDefaults()
        )

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.categoryCount == BuiltInCategory.allCases.count + 1)
    }

    // MARK: - Repeating

    @Test
    func onViewAppear_countsTheExpensesThatRepeat() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        for schedule: RepeatSchedule? in [RepeatSchedule(frequency: .everyMonth), nil] {
            try await repositories.expenses.save(
                ExpenseDraft(
                    title: "Rent",
                    amount: 1200,
                    date: .now,
                    repeatSchedule: schedule
                )
            )
        }
        let sut: SettingsViewModel = try await makeSUT(
            repositories: repositories,
            defaults: try freshDefaults()
        )

        // When
        await sut.onViewAppear()

        // Then
        #expect(sut.repeatingExpenseCount == 1)
    }

    @Test
    func onUserDidConfirmDeleteAll_refreshesTheRepeatingCount() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        try await repositories.expenses.save(
            ExpenseDraft(
                title: "Rent",
                amount: 1200,
                date: .now,
                repeatSchedule: RepeatSchedule(frequency: .everyMonth)
            )
        )
        let sut: SettingsViewModel = try await makeSUT(
            repositories: repositories,
            defaults: try freshDefaults()
        )
        await sut.onViewAppear()

        // When
        await sut.onUserDidConfirmDeleteAll()

        // Then
        #expect(sut.repeatingExpenseCount == 0)
    }

    // MARK: - Delete all data

    @Test
    func onUserDidTapDeleteAll_asksAndDeletesNothing() async throws {
        // Given
        let repositories: Repositories = try await makeRepositoriesWithData()
        let sut: SettingsViewModel = try await makeSUT(
            repositories: repositories,
            defaults: try freshDefaults()
        )

        // When
        sut.onUserDidTapDeleteAll()

        // Then
        let hasExpenses: Bool = try await repositories.expenses.hasExpenses()
        let categories: [ExpenseCategory] = try await repositories.categories.categories()
        let yours: [ExpenseCategory] = categories.filter { !$0.isBuiltIn }
        #expect(sut.isConfirmingDeleteAll)
        #expect(hasExpenses)
        #expect(yours.count == 1)
    }

    @Test
    func onUserDidConfirmDeleteAll_deletesExpensesAndYourCategories() async throws {
        // Given
        let repositories: Repositories = try await makeRepositoriesWithData()
        let sut: SettingsViewModel = try await makeSUT(
            repositories: repositories,
            defaults: try freshDefaults()
        )

        // When
        await sut.onUserDidConfirmDeleteAll()

        // Then
        let hasExpenses: Bool = try await repositories.expenses.hasExpenses()
        let categories: [ExpenseCategory] = try await repositories.categories.categories()
        let yours: [ExpenseCategory] = categories.filter { !$0.isBuiltIn }
        #expect(!hasExpenses)
        #expect(categories.count == BuiltInCategory.allCases.count)
        #expect(yours.isEmpty)
        #expect(!sut.isShowingDeleteAllError)
    }

    @Test
    func onUserDidConfirmDeleteAll_refreshesTheCategoryCount() async throws {
        // Given
        let sut: SettingsViewModel = try await makeSUT(
            repositories: try await makeRepositoriesWithData(),
            defaults: try freshDefaults()
        )
        await sut.onViewAppear()
        try #require(sut.categoryCount == BuiltInCategory.allCases.count + 1)

        // When
        await sut.onUserDidConfirmDeleteAll()

        // Then
        #expect(sut.categoryCount == BuiltInCategory.allCases.count)
    }

    @Test
    func onUserDidConfirmDeleteAll_keepsTheSettings() async throws {
        // Given
        let repositories: Repositories = try await makeRepositoriesWithData()
        let defaults: UserDefaults = try freshDefaults()
        let home: HomeViewModel = HomeViewModel(
            repositories: repositories,
            deletion: ExpenseDeletionState(expenses: repositories.expenses),
            defaults: defaults
        )
        home.onUserDidSelectRange(.year)
        let sut: SettingsViewModel = try await makeSUT(
            repositories: repositories,
            defaults: defaults
        )
        sut.onUserDidTurnVoiceInput(on: false)

        // When
        await sut.onUserDidConfirmDeleteAll()

        // Then
        let reopenedHome: HomeViewModel = HomeViewModel(
            repositories: repositories,
            deletion: ExpenseDeletionState(expenses: repositories.expenses),
            defaults: defaults
        )
        let reopenedSettings: SettingsViewModel = try await makeSUT(defaults: defaults)
        #expect(reopenedHome.range == .year)
        #expect(!reopenedSettings.isVoiceInputOn)
    }

    @Test
    func onUserDidConfirmDeleteAll_showsTheError_whenDeletingFails() async throws {
        // Given
        let repositories: Repositories = try await makeRepositoriesWithData()
        let sut: SettingsViewModel = try await makeSUT(
            repositories: Repositories(
                expenses: FailingExpenseRepository(store: repositories.expenses, failsToDeleteAll: true),
                categories: repositories.categories,
                changes: repositories.changes
            ),
            defaults: try freshDefaults()
        )

        // When
        await sut.onUserDidConfirmDeleteAll()

        // Then
        let hasExpenses: Bool = try await repositories.expenses.hasExpenses()
        #expect(sut.isShowingDeleteAllError)
        #expect(hasExpenses)
    }

    // MARK: - Helpers

    // One expense and one category of the user's own.
    private func makeRepositoriesWithData() async throws -> Repositories {
        let repositories: Repositories = try await Repositories.inMemory()
        let pets: ExpenseCategory = try await repositories.categories.createCategory(
            name: "Pets",
            symbolName: "pawprint"
        )
        _ = try await repositories.expenses.save(
            ExpenseDraft(
                title: "Dog food",
                amount: 42,
                currencyCode: "CAD",
                categoryID: pets.id
            )
        )
        return repositories
    }

    private func makeSUT(
        repositories: Repositories? = nil,
        defaults: UserDefaults,
        availability: VoiceAvailability = .available
    ) async throws -> SettingsViewModel {
        let emptyStore: Repositories = try await Repositories.inMemory()
        return SettingsViewModel(
            repositories: repositories ?? emptyStore,
            currencyCode: "CAD",
            defaults: defaults,
            modelAvailability: FixedAvailability(current: availability)
        )
    }

    private func freshDefaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: UUID().uuidString))
    }
}
