import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

enum VoiceAvailability: Equatable {
    case available
    case unavailable
}

protocol LanguageModelAvailability {
    var current: VoiceAvailability { get }
}

// Asks Foundation Models whether Apple's on-device model is ready.
// `forceUnavailable` defaults to true for now, so the app always behaves as a
// manual-only device until the voice flow is built.
struct SystemLanguageModelAvailability: LanguageModelAvailability {
    var forceUnavailable: Bool = true

    var current: VoiceAvailability {
        guard !forceUnavailable else {
            return .unavailable
        }
        #if canImport(FoundationModels)
        if #available(iOS 26, *) {
            if case .available = SystemLanguageModel.default.availability {
                return .available
            }
        }
        #endif
        return .unavailable
    }
}
