import Foundation
import SaidspendRepository
import Testing
@testable import Saidspend

@Suite("Heard expense", .tags(.voice))
struct HeardExpenseTests {
    // MARK: - Amount

    @Test
    func init_showsTheHeardAmountWithTheCurrencysDecimals() {
        // Given
        let separator: String = Locale.current.decimalSeparator ?? "."

        // When
        let sut: HeardExpense = makeSUT(amount: 42.5)

        // Then
        #expect(sut.amountText == "42" + separator + "50")
        #expect(sut.wasAmountHeard)
    }

    @Test
    func init_leavesTheAmountEmpty_whenNoneWasHeard() {
        // When
        let sut: HeardExpense = makeSUT(amount: nil)

        // Then
        #expect(sut.amountText.isEmpty)
        #expect(!sut.wasAmountHeard)
    }

    @Test
    func amountText_setsTheDraftAmount() {
        // Given
        var sut: HeardExpense = makeSUT(amount: nil)
        let separator: String = Locale.current.decimalSeparator ?? "."

        // When
        sut.amountText = "18" + separator + "75"

        // Then
        #expect(sut.draft.amount == Decimal(string: "18.75"))
    }

    // MARK: - From what was said

    @available(iOS 26, *)
    @Test
    func initSpokenExpense_capitalizesWhatAsTheTitle() {
        // When
        let sut: HeardExpense = makeSUT(spokenExpense: dinner(place: "Sakura Sushi"))

        // Then
        #expect(sut.draft.title == "Dinner at home")
    }

    @available(iOS 26, *)
    @Test
    func initSpokenExpense_keepsThePlace() {
        // When
        let sut: HeardExpense = makeSUT(spokenExpense: dinner(place: " Sakura Sushi "))

        // Then
        #expect(sut.draft.place == "Sakura Sushi")
    }

    @available(iOS 26, *)
    @Test
    func initSpokenExpense_leavesThePlaceEmpty_whenNoneWasSaid() {
        // When
        let sut: HeardExpense = makeSUT(spokenExpense: dinner(place: nil))

        // Then
        #expect(sut.draft.place.isEmpty)
    }

    @available(iOS 26, *)
    @Test
    func initSpokenExpense_worksOutTheAmount() {
        // When
        let sut: HeardExpense = makeSUT(spokenExpense: dinner(place: nil))

        // Then
        #expect(sut.draft.amount == Decimal(string: "42.50"))
        #expect(sut.wasAmountHeard)
    }

    @available(iOS 26, *)
    @Test
    func initSpokenExpense_leavesTheAmountEmpty_whenNoneWasSaid() {
        // When
        let sut: HeardExpense = makeSUT(spokenExpense: dinner(place: nil, amount: nil))

        // Then
        #expect(sut.draft.amount == nil)
        #expect(!sut.wasAmountHeard)
    }

    @available(iOS 26, *)
    @Test
    func initSpokenExpense_leavesTheAmountEmpty_forARefund() {
        // When
        let sut: HeardExpense = HeardExpense(
            spokenExpense: dinner(place: nil),
            spokenText: "Got a refund of forty-two fifty for dinner at home"
        )

        // Then
        #expect(sut.draft.amount == nil)
        #expect(!sut.wasAmountHeard)
    }

    @available(iOS 26, *)
    @Test
    func initSpokenExpense_marksItAsVoiceWithWhatWasSaid() {
        // When
        let sut: HeardExpense = makeSUT(spokenExpense: dinner(place: nil))

        // Then
        #expect(sut.draft.source == .voice)
        #expect(sut.draft.spokenText == Self.spokenText)
    }

    // MARK: - Helpers

    private static let spokenText: String = "Spent forty-two fifty on dinner at home"

    @available(iOS 26, *)
    private func makeSUT(spokenExpense: SpokenExpense) -> HeardExpense {
        HeardExpense(
            spokenExpense: spokenExpense,
            spokenText: Self.spokenText
        )
    }

    @available(iOS 26, *)
    private func dinner(
        place: String?,
        amount: String? = "forty-two fifty"
    ) -> SpokenExpense {
        SpokenExpense(
            what: " dinner at home",
            amount: amount,
            date: nil,
            category: "dinner",
            place: place
        )
    }

    private func makeSUT(amount: Decimal?) -> HeardExpense {
        HeardExpense(
            draft: ExpenseDraft(
                title: "Dinner",
                amount: amount,
                currencyCode: "USD"
            )
        )
    }
}
