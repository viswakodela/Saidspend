import Foundation

/// Whether the user wants the mic on Home. On until they turn it off in Settings.
struct VoiceInputSetting {
    let defaults: UserDefaults

    private static let key: String = "settings.isVoiceInputOn"

    var isOn: Bool {
        get {
            defaults.object(forKey: Self.key) as? Bool ?? true
        }
        nonmutating set {
            defaults.set(newValue, forKey: Self.key)
        }
    }
}
