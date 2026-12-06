import Foundation

@Observable
final class VoiceViewModel {
    private(set) var step: VoiceStep

    private let repositories: Repositories

    init(
        repositories: Repositories,
        step: VoiceStep = .listening
    ) {
        self.repositories = repositories
        self.step = step
    }
}
