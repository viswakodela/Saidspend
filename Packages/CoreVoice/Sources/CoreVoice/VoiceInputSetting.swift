import Foundation

/// Whether the user wants the mic on Home. On until they turn it off in Settings.
public struct VoiceInputSetting {
    private let defaults: UserDefaults

    private static let key: String = "settings.isVoiceInputOn"

    public init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    public var isOn: Bool {
        get {
            defaults.object(forKey: Self.key) as? Bool ?? true
        }
        nonmutating set {
            defaults.set(newValue, forKey: Self.key)
        }
    }
}
