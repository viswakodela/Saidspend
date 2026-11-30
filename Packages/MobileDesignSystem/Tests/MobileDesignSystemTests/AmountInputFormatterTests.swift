import Testing
import MobileDesignSystem

@Suite("Amount input formatter")
struct AmountInputFormatterTests {
    private func format(
        _ text: String,
        separator: String = ".",
        fractionDigits: Int = 2
    ) -> String {
        AmountInputFormatter(decimalSeparator: separator, fractionDigits: fractionDigits).format(text)
    }

    @Test func dropsLetters() {
        #expect(format("1a2b.5c") == "12.5")
    }

    @Test func keepsOnlyTheFirstSeparator() {
        #expect(format("1.2.3") == "1.23")
    }

    @Test func cutsTheFractionToTheCurrencyDigits() {
        #expect(format("4.999") == "4.99")
    }

    @Test func noSeparatorForCurrenciesWithoutCents() {
        #expect(format("1200.5", fractionDigits: 0) == "12005")
    }

    @Test func usesTheGivenSeparator() {
        #expect(format("3,50", separator: ",") == "3,50")
        #expect(format("3.50", separator: ",") == "350")
    }

    @Test func keepsATrailingSeparatorWhileTyping() {
        #expect(format("7.") == "7.")
    }

    @Test func dropsNonASCIIDigits() {
        #expect(format("٣5") == "5")
    }
}
