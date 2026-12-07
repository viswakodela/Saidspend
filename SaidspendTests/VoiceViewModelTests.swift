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

    // MARK: - Stop

    @Test
    func onUserDidTapStop_movesToUnderstanding_whenSomethingWasHeard() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT(
            transcript: VoiceTranscript(
                settledText: "Lunch twelve dollars",
                inProgressText: ""
            )
        )

        // When
        sut.onUserDidTapStop()

        // Then
        #expect(sut.step == .understanding)
    }

    @Test
    func onUserDidTapStop_movesToNotUnderstood_whenNothingWasHeard() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT()

        // When
        sut.onUserDidTapStop()

        // Then
        #expect(sut.step == .notUnderstood)
    }

    // MARK: - Helpers

    private func makeSUT(transcript: VoiceTranscript = .empty) async throws -> VoiceViewModel {
        let repositories: Repositories = try await Repositories.inMemory()
        return VoiceViewModel(
            repositories: repositories,
            transcript: transcript
        )
    }
}
