import CoreVoice
import Foundation
import SaidspendPreviews
import SaidspendRepository
import SaidspendTestSupport
import Testing
@testable import Saidspend

@MainActor
@Suite("Onboarding view model", .tags(.onboarding))
struct OnboardingViewModelTests {
    // MARK: - Showing

    @Test
    func onboarding_isPresented_theFirstTime() throws {
        // When
        let sut: OnboardingViewModel = makeSUT(defaults: try freshDefaults())

        // Then
        #expect(sut.isPresented)
        #expect(sut.step == .addingExpenses)
    }

    @Test
    func onboarding_isPresentedAgain_whenItWasntFinished() throws {
        // Given
        let defaults: UserDefaults = try freshDefaults()
        let previous: OnboardingViewModel = makeSUT(defaults: defaults)
        previous.onUserDidTapContinue()

        // When
        let sut: OnboardingViewModel = makeSUT(defaults: defaults)

        // Then
        #expect(sut.isPresented)
    }

    @Test
    func onboarding_staysAway_afterSkip() throws {
        // Given
        let defaults: UserDefaults = try freshDefaults()
        let previous: OnboardingViewModel = makeSUT(defaults: defaults)
        previous.onUserDidTapSkip()

        // When
        let sut: OnboardingViewModel = makeSUT(defaults: defaults)

        // Then
        #expect(!sut.isPresented)
    }

    @Test
    func onboarding_staysAway_afterGetStarted() throws {
        // Given
        let defaults: UserDefaults = try freshDefaults()
        let previous: OnboardingViewModel = makeSUT(defaults: defaults)
        previous.onUserDidTapGetStarted()

        // When
        let sut: OnboardingViewModel = makeSUT(defaults: defaults)

        // Then
        #expect(!sut.isPresented)
    }

    @Test
    func onboarding_staysAway_afterDeletingAllData() async throws {
        // Given
        let defaults: UserDefaults = try freshDefaults()
        let previous: OnboardingViewModel = makeSUT(defaults: defaults)
        previous.onUserDidTapSkip()
        let settings: SettingsViewModel = SettingsViewModel(
            repositories: try await Repositories.inMemory(),
            defaults: defaults
        )
        await settings.onUserDidConfirmDeleteAll()

        // When
        let sut: OnboardingViewModel = makeSUT(defaults: defaults)

        // Then
        #expect(!sut.isPresented)
    }

    // MARK: - Moving between screens

    @Test
    func onUserDidTapContinue_showsPrivacy() throws {
        // Given
        let sut: OnboardingViewModel = makeSUT(defaults: try freshDefaults())

        // When
        sut.onUserDidTapContinue()

        // Then
        #expect(sut.step == .privacy)
        #expect(sut.isPresented)
    }

    @Test
    func onUserDidSwipe_goesBack() throws {
        // Given
        let sut: OnboardingViewModel = makeSUT(defaults: try freshDefaults())
        sut.onUserDidTapContinue()

        // When
        sut.onUserDidSwipe(to: .addingExpenses)

        // Then
        #expect(sut.step == .addingExpenses)
    }

    @Test
    func onUserDidTapSkip_closesOnboarding() throws {
        // Given
        let sut: OnboardingViewModel = makeSUT(defaults: try freshDefaults())

        // When
        sut.onUserDidTapSkip()

        // Then
        #expect(!sut.isPresented)
    }

    @Test
    func onUserDidTapGetStarted_closesOnboarding() throws {
        // Given
        let sut: OnboardingViewModel = makeSUT(defaults: try freshDefaults())

        // When
        sut.onUserDidTapGetStarted()

        // Then
        #expect(!sut.isPresented)
    }

    // MARK: - Voice

    @Test
    func voice_isExplained_whenItsReady() throws {
        // When
        let sut: OnboardingViewModel = makeSUT(
            defaults: try freshDefaults(),
            availability: FixedAvailability(current: .available)
        )

        // Then
        #expect(sut.canUseVoice)
        #expect(!sut.isVoiceNotReadyYet)
    }

    @Test
    func voice_isExplainedWithANote_whenItsNotReady() throws {
        // When
        let sut: OnboardingViewModel = makeSUT(
            defaults: try freshDefaults(),
            availability: FixedAvailability(current: .notReady)
        )

        // Then
        #expect(sut.canUseVoice)
        #expect(sut.isVoiceNotReadyYet)
    }

    @Test
    func typing_isExplained_whenVoiceIsUnavailable() throws {
        // When
        let sut: OnboardingViewModel = makeSUT(
            defaults: try freshDefaults(),
            availability: FixedAvailability(current: .unavailable)
        )

        // Then
        #expect(!sut.canUseVoice)
        #expect(!sut.isVoiceNotReadyYet)
    }

    @Test
    func note_goesAway_whenVoiceGetsReady() throws {
        // Given
        let availability: ChangingAvailability = ChangingAvailability(current: .notReady)
        let sut: OnboardingViewModel = makeSUT(
            defaults: try freshDefaults(),
            availability: availability
        )

        // When
        availability.current = .available

        // Then
        #expect(sut.canUseVoice)
        #expect(!sut.isVoiceNotReadyYet)
    }

    // MARK: - Helpers

    private func makeSUT(
        defaults: UserDefaults,
        availability: any LanguageModelAvailability = FixedAvailability(current: .available)
    ) -> OnboardingViewModel {
        OnboardingViewModel(
            defaults: defaults,
            modelAvailability: availability
        )
    }

    private func freshDefaults() throws -> UserDefaults {
        try #require(UserDefaults(suiteName: UUID().uuidString))
    }
}
