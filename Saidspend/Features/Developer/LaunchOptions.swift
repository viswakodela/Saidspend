#if DEBUG
import Foundation

/// Launch arguments that set up the app for trying things out and for screenshots.
///
/// - `-sampleData` fills an in-memory store with sample expenses and leaves onboarding out.
/// - `-onboarding` shows onboarding even if it was already seen, also with `-sampleData`.
///   Add `available`, `notReady` or `unavailable` after it to pretend that's what voice can do.
struct LaunchOptions {
    let usesSampleData: Bool

    /// Whether to show or leave out onboarding, or nil to show it only the first time.
    let showsOnboarding: Bool?

    /// What onboarding is told about voice, or nil to ask the phone.
    let onboardingVoiceAvailability: VoiceAvailability?

    init(arguments: [String] = ProcessInfo.processInfo.arguments) {
        usesSampleData = arguments.contains("-sampleData")
        guard let onboardingIndex = arguments.firstIndex(of: "-onboarding") else {
            showsOnboarding = usesSampleData ? false : nil
            onboardingVoiceAvailability = nil
            return
        }
        showsOnboarding = true
        switch arguments.dropFirst(onboardingIndex + 1).first {
        case "available":
            onboardingVoiceAvailability = .available
        case "notReady":
            onboardingVoiceAvailability = .notReady
        case "unavailable":
            onboardingVoiceAvailability = .unavailable
        default:
            onboardingVoiceAvailability = nil
        }
    }
}
#endif
