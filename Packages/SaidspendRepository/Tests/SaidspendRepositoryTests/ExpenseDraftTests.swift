import Foundation
import Testing
import SaidspendRepository

@Suite("Expense draft")
struct ExpenseDraftTests {
    @Test("A new draft is empty and needs an amount")
    func newDraft() {
        let draft: ExpenseDraft = ExpenseDraft()
        #expect(draft.amount == nil)
        #expect(draft.categoryID == nil)
        #expect(draft.source == .manual)
        #expect(draft.missingFields == [.amount, .title])
        #expect(!draft.isComplete)
    }

    @Test("The amount must be more than zero", arguments: [nil, Decimal(0), Decimal(-5)])
    func amountMustBePositive(amount: Decimal?) {
        let draft: ExpenseDraft = ExpenseDraft(title: "Lunch", amount: amount)
        #expect(draft.missingFields == [.amount])
    }

    @Test("An amount and a title are all a draft needs")
    func amountAndTitleAreEnough() {
        let draft: ExpenseDraft = ExpenseDraft(title: "Coffee", amount: Decimal(string: "0.01"))
        #expect(draft.isComplete)
    }

    @Test("An amount without a title is missing the title")
    func amountNeedsTitle() {
        let draft: ExpenseDraft = ExpenseDraft(title: "  ", amount: Decimal(12))
        #expect(draft.missingFields == [.title])
    }

    @Test("Editing starts from the saved expense's values")
    func editingCopiesValues() {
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

        let draft: ExpenseDraft = ExpenseDraft(editing: expense)

        #expect(draft.title == "Milk")
        #expect(draft.amount == 3.5)
        #expect(draft.currencyCode == "EUR")
        #expect(draft.place == "Corner shop")
        #expect(draft.date == expense.date)
        #expect(draft.notes == "2 litres")
        #expect(draft.categoryID == category.id)
        #expect(draft.source == .voice)
        #expect(draft.spokenText == "three fifty on milk")
    }
}
