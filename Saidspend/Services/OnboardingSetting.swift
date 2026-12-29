import Foundation

/// Whether onboarding was skipped or finished. It then never shows again, not even after
/// Delete All Data.
struct OnboardingSetting {
    let defaults: UserDefaults

    private static let key: String = "onboarding.wasSeen"

    var wasSeen: Bool {
        get {
            defaults.bool(forKey: Self.key)
        }
        nonmutating set {
            defaults.set(newValue, forKey: Self.key)
        }
    }
}
