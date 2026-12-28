import Foundation
import Testing
@testable import Saidspend

@MainActor
@Suite("Settings view model", .tags(.settings))
struct SettingsViewModelTests {
    // MARK: - Voice input

    @Test
    func voiceInput_isOn_byDefault() throws {
        // When
        let sut: SettingsViewModel = makeSUT(defaults: try freshDefaults())

        // Then
        #expect(sut.isVoiceInputOn)
    }

    @Test
    func onUserDidTurnVoiceInput_turnsItOff() throws {
        // Given
        let sut: SettingsViewModel = makeSUT(defaults: try freshDefaults())

        // When
        sut.onUserDidTurnVoiceInput(on: false)

        // Then
        #expect(!sut.isVoiceInputOn)
    }

    @Test
    func voiceInput_isRestoredFromDefaults() throws {
        // Given
        let defaults: UserDefaults = try freshDefaults()
        let previous: SettingsViewModel = makeSUT(defaults: defaults)
        previous.onUserDidTurnVoiceInput(on: false)

        // When
        let sut: SettingsViewModel = makeSUT(defaults: defaults)

        // Then
        #expect(!sut.isVoiceInputOn)
    }

    // MARK: - Apple Intelligence

    @Test(arguments: [VoiceAvailability.available, .notReady, .unavailable])
    func voiceAvailability_isTheModels_whenVoiceInputIsOff(availability: VoiceAvailability) throws {
        // Given
        let sut: SettingsViewModel = makeSUT(
            defaults: try freshDefaults(),
            availability: availability
        )

        // When
        sut.onUserDidTurnVoiceInput(on: false)

        // Then
        #expect(sut.voiceAvailability == availability)
    }

    // MARK: - Helpers

    private func makeSUT(
        defaults: UserDefaults,
        availability: VoiceAvailability = .available
    ) -> SettingsViewModel {
        SettingsViewModel(
            currencyCode: "CAD",
            defaults: defaults,
            modelAvailability: FixedAvailability(current: availability)
        )
    }

    private func freshDefaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: UUID().uuidString))
    }
}
