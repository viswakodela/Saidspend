import Foundation
import Testing
@testable import Saidspend

@MainActor
@Suite("Voice view model", .tags(.voice))
struct VoiceViewModelTests {
    // MARK: - Steps

    @Test
    func init_startsOnListening() async throws {
        // When
        let sut: VoiceViewModel = try await makeSUT()

        // Then
        #expect(sut.step == .listening)
    }

    // MARK: - Helpers

    private func makeSUT() async throws -> VoiceViewModel {
        let repositories: Repositories = try await Repositories.inMemory()
        return VoiceViewModel(repositories: repositories)
    }
}
