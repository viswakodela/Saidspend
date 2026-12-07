import Foundation

@Observable
final class VoiceViewModel {
    private(set) var step: VoiceStep
    private(set) var transcript: VoiceTranscript

    /// How loud the mic has been lately, oldest first, each from 0 (silence) to 1.
    private(set) var audioLevels: [Double]

    private let repositories: Repositories

    init(
        repositories: Repositories,
        step: VoiceStep = .listening,
        transcript: VoiceTranscript = .empty,
        audioLevels: [Double] = []
    ) {
        self.repositories = repositories
        self.step = step
        self.transcript = transcript
        self.audioLevels = audioLevels
    }

    // Stop with no words goes to "Didn't catch that" (docs/VOICE.md).
    func onUserDidTapStop() {
        step = transcript.isEmpty ? .notUnderstood : .understanding
    }
}
