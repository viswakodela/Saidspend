import CoreVoice
@testable import Saidspend

/// Stands in for Apple's model, so a test decides whether voice can be used.
struct FixedAvailability: LanguageModelAvailability {
    let current: VoiceAvailability
}
