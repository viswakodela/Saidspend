import Foundation
import SaidspendRepository
import Testing
@testable import SaidspendShared

@Suite("Money")
struct MoneyTests {
    @Test
    func currency_addsWhatWasSpentInOtherCurrencies() {
        // Given
        let sut: Decimal = 64

        // When
        let text: String = sut.currency("USD", others: ["EUR": 12])

        // Then
        let dollars: String = sut.currency("USD")
        let euros: String = Decimal(12).currency("EUR")
        #expect(text == "\(dollars) + \(euros)")
    }
}
