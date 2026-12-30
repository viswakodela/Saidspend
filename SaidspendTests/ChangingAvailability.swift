import CoreVoice
import Observation
@testable import Saidspend

/// Stands in for Apple's model when a test changes its mind about voice, such as when the model
/// finishes downloading.
@Observable
final class ChangingAvailability: LanguageModelAvailability {
    var current: VoiceAvailability

    init(current: VoiceAvailability) {
        self.current = current
    }
}
