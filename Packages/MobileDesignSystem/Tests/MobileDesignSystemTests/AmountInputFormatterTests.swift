import Foundation
import Testing
import MobileDesignSystem

// Runs each behaviour in a dot locale (US) and a comma locale (Germany).
// Inputs and expectations are built from the locale's own decimal separator,
// so no test hard-codes "." or ",".
@Suite("Amount input formatter")
struct AmountInputFormatterTests {
    @Test(arguments: locales)
    func format_dropsLetters(locale: Locale) throws {
        // Given
        let sut: AmountInputFormatter = makeSUT(locale: locale)
        let separator: String = try decimalSeparator(of: locale)

        // When
        let result: String = sut.format("1a2b" + separator + "5c")

        // Then
        #expect(result == "12" + separator + "5")
    }

    @Test(arguments: locales)
    func format_keepsOnlyTheFirstSeparator(locale: Locale) throws {
        // Given
        let sut: AmountInputFormatter = makeSUT(locale: locale)
        let separator: String = try decimalSeparator(of: locale)

        // When
        let result: String = sut.format("1" + separator + "2" + separator + "3")

        // Then
        #expect(result == "1" + separator + "23")
    }

    @Test(arguments: locales)
    func format_cutsTheFractionToTheCurrencyDigits(locale: Locale) throws {
        // Given
        let sut: AmountInputFormatter = makeSUT(locale: locale)
        let separator: String = try decimalSeparator(of: locale)

        // When
        let result: String = sut.format("4" + separator + "999")

        // Then
        #expect(result == "4" + separator + "99")
    }

    @Test(arguments: locales)
    func format_dropsTheSeparator_whenCurrencyHasNoCents(locale: Locale) throws {
        // Given
        let sut: AmountInputFormatter = makeSUT(locale: locale, fractionDigits: 0)
        let separator: String = try decimalSeparator(of: locale)

        // When
        let result: String = sut.format("1200" + separator + "5")

        // Then
        #expect(result == "12005")
    }

    @Test(arguments: locales)
    func format_keepsATrailingSeparatorWhileTyping(locale: Locale) throws {
        // Given
        let sut: AmountInputFormatter = makeSUT(locale: locale)
        let separator: String = try decimalSeparator(of: locale)

        // When
        let result: String = sut.format("7" + separator)

        // Then
        #expect(result == "7" + separator)
    }

    @Test
    func format_dropsNonASCIIDigits() {
        // Given
        let sut: AmountInputFormatter = makeSUT(locale: unitedStates)

        // When
        let result: String = sut.format("٣5")

        // Then
        #expect(result == "5")
    }

    @Test
    func format_dropsASeparatorThatIsNotTheLocales() throws {
        // Given
        let sut: AmountInputFormatter = makeSUT(locale: germany)
        let otherSeparator: String = try decimalSeparator(of: unitedStates)
        try #require(otherSeparator != (try decimalSeparator(of: germany)))

        // When
        let result: String = sut.format("3" + otherSeparator + "50")

        // Then
        #expect(result == "350")
    }

    // MARK: - Helpers

    private static let unitedStates: Locale = Locale(identifier: "en_US")
    private static let germany: Locale = Locale(identifier: "de_DE")
    private static let locales: [Locale] = [
        unitedStates,
        germany,
    ]

    private var unitedStates: Locale {
        Self.unitedStates
    }

    private var germany: Locale {
        Self.germany
    }

    private func makeSUT(
        locale: Locale,
        fractionDigits: Int = 2
    ) -> AmountInputFormatter {
        AmountInputFormatter(locale: locale, fractionDigits: fractionDigits)
    }

    private func decimalSeparator(of locale: Locale) throws -> String {
        try #require(locale.decimalSeparator)
    }
}
