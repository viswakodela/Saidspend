import Testing
import MobileDesignSystem

@Suite("Amount input formatter")
struct AmountInputFormatterTests {
    @Test
    func format_dropsLetters() {
        // Given
        let sut: AmountInputFormatter = makeSUT()

        // When
        let result: String = sut.format("1a2b.5c")

        // Then
        #expect(result == "12.5")
    }

    @Test
    func format_keepsOnlyTheFirstSeparator() {
        // Given
        let sut: AmountInputFormatter = makeSUT()

        // When
        let result: String = sut.format("1.2.3")

        // Then
        #expect(result == "1.23")
    }

    @Test
    func format_cutsTheFractionToTheCurrencyDigits() {
        // Given
        let sut: AmountInputFormatter = makeSUT()

        // When
        let result: String = sut.format("4.999")

        // Then
        #expect(result == "4.99")
    }

    @Test
    func format_dropsTheSeparator_whenCurrencyHasNoCents() {
        // Given
        let sut: AmountInputFormatter = makeSUT(fractionDigits: 0)

        // When
        let result: String = sut.format("1200.5")

        // Then
        #expect(result == "12005")
    }

    @Test
    func format_keepsTheGivenSeparator() {
        // Given
        let sut: AmountInputFormatter = makeSUT(separator: ",")

        // When
        let result: String = sut.format("3,50")

        // Then
        #expect(result == "3,50")
    }

    @Test
    func format_dropsOtherSeparators() {
        // Given
        let sut: AmountInputFormatter = makeSUT(separator: ",")

        // When
        let result: String = sut.format("3.50")

        // Then
        #expect(result == "350")
    }

    @Test
    func format_keepsATrailingSeparatorWhileTyping() {
        // Given
        let sut: AmountInputFormatter = makeSUT()

        // When
        let result: String = sut.format("7.")

        // Then
        #expect(result == "7.")
    }

    @Test
    func format_dropsNonASCIIDigits() {
        // Given
        let sut: AmountInputFormatter = makeSUT()

        // When
        let result: String = sut.format("٣5")

        // Then
        #expect(result == "5")
    }

    // MARK: - Helpers

    private func makeSUT(
        separator: String = ".",
        fractionDigits: Int = 2
    ) -> AmountInputFormatter {
        AmountInputFormatter(decimalSeparator: separator, fractionDigits: fractionDigits)
    }
}
