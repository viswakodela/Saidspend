import Foundation
import SwiftData
import Testing
import SaidspendRepository
@testable import SaidspendStoreSwiftData

@Suite("Expenses")
struct ExpenseStoreTests {
    // MARK: Saving

    @Test("Saving a draft returns a complete expense with an ID and timestamps")
    func save() async throws {
        let store = try await makeStore()
        let groceries = try await store.category(.groceries)
        let draft = try ExpenseDraft(
            title: " Milk ",
            amount: 3.5,
            currencyCode: "EUR",
            place: "Corner shop",
            date: day(2026, 11, 3),
            categoryID: groceries.id,
            source: .voice,
            spokenText: "three fifty on milk"
        )

        let saved = try await store.save(draft)

        #expect(saved.title == "Milk")
        #expect(saved.amount == 3.5)
        #expect(saved.currencyCode == "EUR")
        #expect(saved.category == groceries)
        #expect(saved.source == .voice)
        #expect(saved.spokenText == "three fifty on milk")
        #expect(try await store.expense(id: saved.id) == saved)
    }

    @Test("A draft without an amount can't be saved")
    func incompleteDraft() async throws {
        let store = try await makeStore()
        await #expect(throws: RepositoryError.incompleteDraft(missing: [.amount])) {
            try await store.save(ExpenseDraft(title: "Lunch"))
        }
        #expect(try await store.allExpenses().isEmpty)
    }

    @Test("A draft with no category, or a category that's gone, is saved as Other")
    func missingCategoryBecomesOther() async throws {
        let store = try await makeStore()
        let noCategory = try await store.save(ExpenseDraft(amount: 5))
        let goneCategory = try await store.save(ExpenseDraft(amount: 5, categoryID: UUID()))

        #expect(noCategory.category.isOther)
        #expect(goneCategory.category.isOther)
    }

    @Test("Amounts are saved exactly", arguments: ["0.30", "42.50", "1999.99", "0.01"])
    func amountIsExact(text: String) async throws {
        let store = try await makeStore()
        let amount = try #require(Decimal(string: text))
        let saved = try await store.save(ExpenseDraft(amount: amount))
        #expect(try await store.expense(id: saved.id)?.amount == amount)
    }

    @Test("A stored expense with no category is shown as Other")
    func nilCategoryMapsToOther() async throws {
        let store = try await makeStore()
        let context = ModelContext(store.modelContainer)
        let orphan = ExpenseEntity(category: nil)
        orphan.amount = 9
        context.insert(orphan)
        try context.save()

        #expect(try await store.expense(id: orphan.id)?.category.isOther == true)
    }

    // MARK: Updating, deleting, undo

    @Test("Updating changes the fields and the updated date, not the created date")
    func update() async throws {
        let store = try await makeStore()
        let saved = try await store.save(ExpenseDraft(title: "Lunch", amount: 12))
        var draft = ExpenseDraft(editing: saved)
        draft.title = "Team lunch"
        draft.amount = 48

        let updated = try await store.update(saved.id, with: draft)

        #expect(updated.title == "Team lunch")
        #expect(updated.amount == 48)
        #expect(updated.createdAt == saved.createdAt)
        #expect(updated.updatedAt >= saved.updatedAt)
    }

    @Test("Updating or deleting an unknown expense fails")
    func unknownExpense() async throws {
        let store = try await makeStore()
        await #expect(throws: RepositoryError.notFound) {
            try await store.update(UUID(), with: ExpenseDraft(amount: 1))
        }
        await #expect(throws: RepositoryError.notFound) {
            try await store.delete(UUID())
        }
    }

    @Test("Delete then Undo puts the expense back exactly as it was")
    func deleteAndRestore() async throws {
        let store = try await makeStore()
        let travel = try await store.category(.travel)
        let saved = try await store.save(
            ExpenseDraft(
                title: "Train",
                amount: 27,
                place: "Station",
                categoryID: travel.id
            )
        )

        let deleted = try await store.delete(saved.id)
        #expect(deleted == saved)
        #expect(try await store.expense(id: saved.id) == nil)

        try await store.restore(deleted)
        #expect(try await store.expense(id: saved.id) == saved)
    }

    @Test("Delete all removes expenses and custom categories, but keeps the built-ins")
    func deleteAll() async throws {
        let store = try await makeStore()
        try await store.createCategory(name: "Pets", symbolName: "pawprint")
        try await store.save(ExpenseDraft(amount: 1))

        try await store.deleteAll()

        #expect(try await store.allExpenses().isEmpty)
        #expect(try await store.categories().count == BuiltInCategory.allCases.count)
    }

}
