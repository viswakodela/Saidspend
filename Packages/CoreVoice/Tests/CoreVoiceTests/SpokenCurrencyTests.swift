import Foundation
import SaidspendTestSupport
import Testing
@testable import CoreVoice

@Suite("Spoken currency", .tags(.voice))
struct SpokenCurrencyTests {
    // MARK: - Foreign

    @Test(arguments: ["thirty euros", "€30", "20 quid", "£20", "500 yen", "20 US dollars", "US$20"])
    func foreignAmount_isTheWords_whenTheCurrencyIsForeign(phrase: String) {
        // When
        let foreignAmount: String? = makeSUT(phrase: phrase)

        // Then
        #expect(foreignAmount == phrase)
    }

    @Test
    func foreignAmount_isTheWords_forDollarsWhenTheUserHasEuros() {
        // When
        let foreignAmount: String? = makeSUT(phrase: "$20", currencyCode: "EUR")

        // Then
        #expect(foreignAmount == "$20")
    }

    @Test(arguments: [
        ("Thirty euros for lunch", "thirty euros"),
        ("Lunch was €thirty", "€thirty"),
        ("Thirty US dollars, for gas", "thirty US dollars"),
    ])
    func foreignAmount_addsTheCurrency_whenTheModelLeftItOut(
        spokenText: String,
        expected: String
    ) {
        // When
        let foreignAmount: String? = makeSUT(phrase: "thirty", spokenText: spokenText)

        // Then
        #expect(foreignAmount == expected)
    }

    // MARK: - Not foreign

    @Test(arguments: ["thirty dollars", "$30", "twenty bucks", "20 Canadian dollars", "forty-two fifty", "fifty cents"])
    func foreignAmount_isNil_forTheUsersCurrencyOrNone(phrase: String) {
        // When
        let foreignAmount: String? = makeSUT(phrase: phrase)

        // Then
        #expect(foreignAmount == nil)
    }

    @Test
    func foreignAmount_isNil_whenTheUsersCurrencySharesTheName() {
        // When
        let foreignAmount: String? = makeSUT(phrase: "200 pesos", currencyCode: "CLP")

        // Then
        #expect(foreignAmount == nil)
    }

    @Test
    func foreignAmount_ignoresTheCurrencyOfAnotherExpense() {
        // When
        let foreignAmount: String? = makeSUT(
            phrase: "twelve",
            spokenText: "Twelve for lunch and thirty euros for gas"
        )

        // Then
        #expect(foreignAmount == nil)
    }

    // MARK: - Helpers

    private func makeSUT(
        phrase: String,
        spokenText: String? = nil,
        currencyCode: String = "CAD"
    ) -> String? {
        SpokenCurrency.foreignAmount(
            in: phrase,
            spokenText: spokenText ?? "Spent \(phrase) on lunch",
            currencyCode: currencyCode
        )
    }
}
