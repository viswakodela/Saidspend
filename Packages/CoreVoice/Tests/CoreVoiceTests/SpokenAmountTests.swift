import Foundation
import SaidspendTestSupport
import Testing
@testable import CoreVoice

@Suite("Spoken amount", .tags(.voice))
struct SpokenAmountTests {
    // MARK: - Words

    @Test(arguments: [
        ("forty-two fifty", "42.50"),
        ("forty two fifty", "42.50"),
        ("twelve fifty", "12.50"),
        ("two fifty", "2.50"),
        ("five ninety nine", "5.99"),
        ("twenty bucks", "20"),
        ("twenty five", "25"),
        ("twelve dollars", "12"),
        ("forty two dollars and fifty cents", "42.50"),
        ("fifty cents", "0.50"),
        ("one hundred", "100"),
        ("a hundred and fifty", "150"),
        ("two hundred fifty", "250"),
        ("fifteen hundred", "1500"),
        ("two thousand", "2000"),
        ("two thousand five hundred", "2500"),
        ("two grand", "2000"),
    ])
    func value_readsWords(phrase: String, expected: String) {
        // When
        let value: Decimal? = SpokenAmount.value(in: phrase)

        // Then
        #expect(value == Decimal(string: expected))
    }

    // MARK: - Digits

    @Test(arguments: [
        ("$12", "12"),
        ("$42.50", "42.50"),
        ("42.5", "42.5"),
        ("1,200", "1200"),
        ("$1,200.75", "1200.75"),
        ("1.5k", "1500"),
        ("2k", "2000"),
        ("12 dollars", "12"),
        ("42 dollars 50 cents", "42.50"),
        ("50 cents", "0.50"),
    ])
    func value_readsDigits(phrase: String, expected: String) {
        // When
        let value: Decimal? = SpokenAmount.value(in: phrase)

        // Then
        #expect(value == Decimal(string: expected))
    }

    // MARK: - Nothing to read

    @Test(arguments: ["", "dinner", "some money", "zero", "$0"])
    func value_isNil_whenNoAmountCanBeRead(phrase: String) {
        // When
        let value: Decimal? = SpokenAmount.value(in: phrase)

        // Then
        #expect(value == nil)
    }

    // MARK: - Refunds

    @Test(arguments: [
        "Got a refund of twelve dollars",
        "My salary came in",
        "They reimbursed me forty bucks",
        "Got an income tax refund of forty bucks",
    ])
    func isRefundOrIncome_isTrue_forRefundsAndIncome(spokenText: String) {
        // When
        let isRefund: Bool = SpokenAmount.isRefundOrIncome(in: spokenText)

        // Then
        #expect(isRefund)
    }

    @Test(arguments: ["Spent forty-two fifty on dinner", "Paid $1,200 for income tax"])
    func isRefundOrIncome_isFalse_forAnExpense(spokenText: String) {
        // When
        let isRefund: Bool = SpokenAmount.isRefundOrIncome(in: spokenText)

        // Then
        #expect(!isRefund)
    }
}
