import SaidspendTestSupport
import Testing
@testable import CoreVoice

@Suite("Transcript builder", .tags(.voice))
struct TranscriptBuilderTests {
    // MARK: - Guesses

    @Test
    func add_showsAGuessAsInProgress() {
        // Given
        var sut: TranscriptBuilder = makeSUT()

        // When
        let transcript: Transcript = sut.add("Lunch", isFinal: false)

        // Then
        #expect(transcript == Transcript(settledText: "", inProgressText: "Lunch"))
    }

    @Test
    func add_replacesTheLastGuess_whenANewGuessComes() {
        // Given
        var sut: TranscriptBuilder = makeSUT()
        _ = sut.add("Lunch", isFinal: false)

        // When
        let transcript: Transcript = sut.add("Lunch twelve", isFinal: false)

        // Then
        #expect(transcript == Transcript(settledText: "", inProgressText: "Lunch twelve"))
    }

    @Test
    func add_keepsSettledWords_whenAGuessComesAfterThem() {
        // Given
        var sut: TranscriptBuilder = makeSUT()
        _ = sut.add("Lunch twelve", isFinal: true)

        // When
        let transcript: Transcript = sut.add("dollars", isFinal: false)

        // Then
        #expect(transcript == Transcript(settledText: "Lunch twelve", inProgressText: "dollars"))
    }

    // MARK: - Final words

    @Test
    func add_movesTheGuessToSettled_whenTheWordsAreFinal() {
        // Given
        var sut: TranscriptBuilder = makeSUT()
        _ = sut.add("Lunch twelve", isFinal: false)

        // When
        let transcript: Transcript = sut.add("Lunch twelve", isFinal: true)

        // Then
        #expect(transcript == Transcript(settledText: "Lunch twelve", inProgressText: ""))
    }

    @Test
    func add_joinsFinalPiecesWithOneSpace() {
        // Given
        var sut: TranscriptBuilder = makeSUT()
        _ = sut.add("Lunch twelve", isFinal: true)

        // When
        let transcript: Transcript = sut.add(" dollars ", isFinal: true)

        // Then
        #expect(transcript.settledText == "Lunch twelve dollars")
    }

    @Test
    func add_clearsTheGuessAndAddsNothing_whenAFinalPieceIsEmpty() {
        // Given
        var sut: TranscriptBuilder = makeSUT()
        _ = sut.add("Lunch", isFinal: true)
        _ = sut.add("umm", isFinal: false)

        // When
        let transcript: Transcript = sut.add("", isFinal: true)

        // Then
        #expect(transcript == Transcript(settledText: "Lunch", inProgressText: ""))
    }

    // MARK: - Helpers

    private func makeSUT() -> TranscriptBuilder {
        TranscriptBuilder()
    }
}
