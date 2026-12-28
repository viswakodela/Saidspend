import Testing
import MobileDesignSystem

@Suite("Maximum length formatter")
struct MaximumLengthFormatterTests {
    @Test(arguments: ["", "Gym", "12345"])
    func format_keepsTextWithinTheLimit(text: String) {
        // Given
        let sut: MaximumLengthFormatter = makeSUT()

        // When
        let result: String = sut.format(text)

        // Then
        #expect(result == text)
    }

    @Test
    func format_dropsWhatIsPastTheLimit() {
        // Given
        let sut: MaximumLengthFormatter = makeSUT()

        // When
        let result: String = sut.format("1234🐶67")

        // Then
        #expect(result == "1234🐶")
    }

    // MARK: - Helpers

    private func makeSUT() -> MaximumLengthFormatter {
        MaximumLengthFormatter(5)
    }
}
