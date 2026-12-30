#if DEBUG
import CoreVoice

/// Pretends the phone can, can't yet or never can use voice, for previews and screenshots.
struct SimulatedAvailability: LanguageModelAvailability {
    let current: VoiceAvailability
}
#endif
