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
// Release builds force it off until the voice flow is built; debug builds run
// the real check, so the voice flow can be tried on a device with Apple Intelligence.
struct SystemLanguageModelAvailability: LanguageModelAvailability {
    #if DEBUG
    var forceUnavailable: Bool = false
    #else
    var forceUnavailable: Bool = true
    #endif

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
