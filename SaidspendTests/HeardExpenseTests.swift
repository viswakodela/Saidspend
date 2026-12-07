import Foundation
import SaidspendRepository
import Testing
@testable import Saidspend

@Suite("Heard expense", .tags(.voice))
struct HeardExpenseTests {
    // MARK: - Amount

    @Test
    func init_showsTheHeardAmount() {
        // When
        let sut: HeardExpense = makeSUT(amount: 42)

        // Then
        #expect(sut.amountText == "42")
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

    // MARK: - Helpers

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
