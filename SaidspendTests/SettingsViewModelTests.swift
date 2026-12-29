import Foundation
import SaidspendRepository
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

    // MARK: - Helpers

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
