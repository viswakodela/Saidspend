import Foundation
import Testing
@testable import Saidspend

@MainActor
@Suite("Add expense sheet", .tags(.home))
struct AddExpenseSheetTests {
    @Test
    func isVoiceAvailable_isFalse_whenModelIsUnavailable() async throws {
        // When
        let sut: HomeViewModel = try await makeSUT(availability: .unavailable)

        // Then
        #expect(!sut.isVoiceAvailable)
    }

    @Test
    func isVoiceAvailable_isTrue_whenModelIsAvailable() async throws {
        // When
        let sut: HomeViewModel = try await makeSUT(availability: .available)

        // Then
        #expect(sut.isVoiceAvailable)
    }

    @Test
    func onUserDidTapAddManually_opensManualEntry() async throws {
        // Given
        let sut: HomeViewModel = try await makeSUT(availability: .available)

        // When
        sut.onUserDidTapAddManually()

        // Then
        #expect(sut.addExpenseSheet == .manualEntry)
    }

    @Test
    func onUserDidTapSayExpense_opensVoice() async throws {
        // Given
        let sut: HomeViewModel = try await makeSUT(availability: .available)

        // When
        sut.onUserDidTapSayExpense()

        // Then
        #expect(sut.addExpenseSheet == .voice)
    }

    @Test
    func onUserDidTapTypeInstead_swapsVoiceForManualEntry() async throws {
        // Given
        let sut: HomeViewModel = try await makeSUT(availability: .available)
        sut.onUserDidTapSayExpense()

        // When
        sut.onUserDidTapTypeInstead()

        // Then
        #expect(sut.addExpenseSheet == .manualEntry)
    }

    @Test
    func systemAvailability_isUnavailable_whenForcedOff() {
        // When
        let sut: SystemLanguageModelAvailability = makeSUT(forceUnavailable: true)

        // Then
        #expect(sut.current == .unavailable)
    }

    // MARK: - Helpers

    private struct FixedAvailability: LanguageModelAvailability {
        let current: VoiceAvailability
    }

    private func makeSUT(availability: VoiceAvailability) async throws -> HomeViewModel {
        let repositories: Repositories = try await Repositories.inMemory()
        return HomeViewModel(
            repositories: repositories,
            notificationCenter: NotificationCenter(),
            modelAvailability: FixedAvailability(current: availability)
        )
    }

    private func makeSUT(forceUnavailable: Bool) -> SystemLanguageModelAvailability {
        SystemLanguageModelAvailability(forceUnavailable: forceUnavailable)
    }
}
