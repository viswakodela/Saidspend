import Foundation
import Testing
import SaidspendRepository

@Suite("Expense draft")
struct ExpenseDraftTests {
    @Test
    func init_isEmptyAndNeedsAmountAndTitle() {
        // When
        let sut: ExpenseDraft = makeSUT()

        // Then
        #expect(sut.amount == nil)
        #expect(sut.categoryID == nil)
        #expect(sut.source == .manual)
        #expect(sut.missingFields == [.amount, .title])
        #expect(!sut.isComplete)
    }

    @Test(arguments: [nil, Decimal(0), Decimal(-5)])
    func missingFields_containsAmount_whenAmountIsNotPositive(amount: Decimal?) {
        // When
        let sut: ExpenseDraft = makeSUT(title: "Lunch", amount: amount)

        // Then
        #expect(sut.missingFields == [.amount])
    }

    @Test
    func isComplete_isTrue_whenAmountAndTitleAreSet() {
        // When
        let sut: ExpenseDraft = makeSUT(title: "Coffee", amount: Decimal(string: "0.01"))

        // Then
        #expect(sut.isComplete)
    }

    @Test
    func missingFields_containsTitle_whenTitleIsBlank() {
        // When
        let sut: ExpenseDraft = makeSUT(title: "  ", amount: Decimal(12))

        // Then
        #expect(sut.missingFields == [.title])
    }

    @Test
    func initEditing_copiesTheExpensesValues() {
        // Given
        let category: ExpenseCategory = ExpenseCategory(
            name: "Groceries",
            symbolName: "cart",
            sortOrder: 1,
            builtIn: .groceries
        )
        let expense: Expense = Expense(
            title: "Milk",
            amount: 3.5,
            currencyCode: "EUR",
            place: "Corner shop",
            date: Date(timeIntervalSince1970: 1_000_000),
            notes: "2 litres",
            category: category,
            source: .voice,
            spokenText: "three fifty on milk"
        )

        // When
        let sut: ExpenseDraft = makeSUT(editing: expense)

        // Then
        #expect(sut.title == "Milk")
        #expect(sut.amount == 3.5)
        #expect(sut.currencyCode == "EUR")
        #expect(sut.place == "Corner shop")
        #expect(sut.date == expense.date)
        #expect(sut.notes == "2 litres")
        #expect(sut.categoryID == category.id)
        #expect(sut.source == .voice)
        #expect(sut.spokenText == "three fifty on milk")
    }

    // MARK: - Helpers

    private func makeSUT(
        title: String = "",
        amount: Decimal? = nil
    ) -> ExpenseDraft {
        ExpenseDraft(title: title, amount: amount)
    }

    private func makeSUT(editing expense: Expense) -> ExpenseDraft {
        ExpenseDraft(editing: expense)
    }
}
