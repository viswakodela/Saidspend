import Foundation
import SwiftData
import Testing
@testable import Saidspend

@Suite("Expense")
struct ExpenseTests {
    @Test("A new expense starts as a manual entry with no category or transcript")
    func defaults() {
        let expense = Expense(title: "Dinner", amount: 42.5, currencyCode: "USD")

        #expect(expense.source == .manual)
        #expect(expense.category == nil)
        #expect(expense.spokenText == nil)
        #expect(expense.place.isEmpty)
        #expect(expense.notes.isEmpty)
        #expect(expense.createdAt == expense.updatedAt)
    }

    @Test("Source is stored as a string and reads back")
    func sourceRoundTrip() {
        let expense = Expense(title: "Coffee", amount: 4, source: .voice, spokenText: "four dollars on coffee")
        #expect(expense.sourceRawValue == "voice")
        #expect(expense.source == .voice)

        expense.sourceRawValue = "something-from-a-newer-version"
        #expect(expense.source == .manual)
    }

    @Test("Amounts and currency are saved exactly", arguments: ["0.30", "42.50", "1999.99", "0.01"])
    func amountIsExact(amountText: String) throws {
        let store = try TestStore()
        let amount = try #require(Decimal(string: amountText))
        store.context.insert(Expense(title: "Test", amount: amount, currencyCode: "EUR"))
        try store.context.save()

        let saved = try #require(try store.freshFetch(FetchDescriptor<Expense>()).first)
        #expect(saved.amount == amount)
        #expect(saved.currencyCode == "EUR")
    }

    @Test("Decimal keeps sums exact where Double wouldn't")
    func decimalSum() {
        let expenses = [Expense(title: "A", amount: Decimal(string: "0.1")!), Expense(title: "B", amount: Decimal(string: "0.2")!)]
        let total = expenses.reduce(Decimal.zero) { $0 + $1.amount }
        #expect(total == Decimal(string: "0.3"))
    }
}
