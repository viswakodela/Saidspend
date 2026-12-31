#if DEBUG
import CoreVoice

/// The word after `-onboarding` that picks what voice can do.
enum LaunchVoiceState: String {
    case available
    case notReady
    case unavailable

    var voiceAvailability: VoiceAvailability {
        switch self {
        case .available:
            .available
        case .notReady:
            .notReady
        case .unavailable:
            .unavailable
        }
    }
}
#endif
