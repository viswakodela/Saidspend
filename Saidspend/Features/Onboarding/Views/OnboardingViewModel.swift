import CoreVoice
import Foundation

@Observable
final class OnboardingViewModel {
    // MARK: - State

    /// True until the user skips or finishes. The app shows Home instead once it's false.
    private(set) var isPresented: Bool
    private(set) var step: OnboardingStep = .addingExpenses

    /// Whether the mic works here, now or once Apple Intelligence is ready. Without it, onboarding
    /// explains typing and doesn't mention the mic.
    var canUseVoice: Bool {
        modelAvailability.current != .unavailable
    }

    /// Apple Intelligence is turned off or still downloading, so the mic turns on later.
    var isVoiceNotReadyYet: Bool {
        modelAvailability.current == .notReady
    }

    // MARK: - Dependencies
    private let setting: OnboardingSetting
    private let modelAvailability: any LanguageModelAvailability

    // MARK: - Init

    /// Leave out `isPresented` to show onboarding only to someone who hasn't seen it.
    init(
        isPresented: Bool? = nil,
        defaults: UserDefaults = .standard,
        modelAvailability: any LanguageModelAvailability = SystemLanguageModelAvailability()
    ) {
        let setting: OnboardingSetting = OnboardingSetting(defaults: defaults)
        self.setting = setting
        self.modelAvailability = modelAvailability
        self.isPresented = isPresented ?? !setting.wasSeen
    }

    // MARK: - User actions
    func onUserDidSwipe(to step: OnboardingStep) {
        self.step = step
    }

    func onUserDidTapContinue() {
        step = .privacy
    }

    func onUserDidTapSkip() {
        finish()
    }

    func onUserDidTapGetStarted() {
        finish()
    }

    // MARK: - Finishing
    private func finish() {
        setting.wasSeen = true
        isPresented = false
    }
}
