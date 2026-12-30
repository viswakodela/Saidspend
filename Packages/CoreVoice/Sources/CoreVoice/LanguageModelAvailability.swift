import Foundation
import FoundationModels

/// Whether an expense can be added by voice, which decides how Home shows the mic.
public enum VoiceAvailability: Equatable {
    case available

    /// Apple Intelligence is turned off or still downloading, so voice can work later.
    /// Home dims the mic, and tapping it explains why.
    case notReady

    /// Voice can't work on this phone or in its language. Home has no mic.
    case unavailable
}

public protocol LanguageModelAvailability {
    var current: VoiceAvailability { get }
}

/// Asks Foundation Models whether Apple's on-device model is ready.
///
/// `SystemLanguageModel` is `@Observable`, so a view that reads `current` in its body redraws
/// when the answer changes, such as when the model finishes downloading.
public struct SystemLanguageModelAvailability: LanguageModelAvailability {
    // The phone's languages in the user's order, such as ["fr-CA", "en-CA"]. Not
    // `Locale.current`: the app is only in English, so that says English on a French phone too.
    let phoneLanguages: [String]

    public init(phoneLanguages: [String] = Locale.preferredLanguages) {
        self.phoneLanguages = phoneLanguages
    }

    public var current: VoiceAvailability {
        guard #available(iOS 26, *), isPhoneInEnglish else {
            return .unavailable
        }
        return Self.voiceAvailability(for: SystemLanguageModel.default.availability)
    }

    // Spoken dates and amounts are only read in English for now (#63).
    var isPhoneInEnglish: Bool {
        guard let phoneLanguage = phoneLanguages.first else {
            return false
        }
        return Locale.Language(identifier: phoneLanguage).languageCode == .english
    }

    @available(iOS 26, *)
    static func voiceAvailability(for model: SystemLanguageModel.Availability) -> VoiceAvailability {
        switch model {
        case .available:
            .available
        case .unavailable(.appleIntelligenceNotEnabled), .unavailable(.modelNotReady):
            .notReady
        case .unavailable:
            .unavailable
        @unknown default:
            .unavailable
        }
    }
}
