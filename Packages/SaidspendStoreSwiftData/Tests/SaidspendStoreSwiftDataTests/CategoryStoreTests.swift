import Foundation
import SwiftData
import Testing
import SaidspendRepository
@testable import SaidspendStoreSwiftData

@Suite("Categories")
struct CategoryStoreTests {
    // MARK: Seeding

    @Test("Seeding creates the nine built-ins in order, with Other last")
    func seedsDefaults() async throws {
        let store: SwiftDataStore = try await makeStore()
        let categories: [ExpenseCategory] = try await store.categories()
        #expect(categories.map(\.name) == [
            "Food & Dining",
            "Groceries",
            "Transport",
            "Shopping",
            "Bills & Utilities",
            "Entertainment",
            "Health",
            "Travel",
            "Other",
        ])
        #expect(categories.allSatisfy { $0.isBuiltIn })
    }

    @Test("Seeding again adds nothing")
    func seedingIsIdempotent() async throws {
        let store: SwiftDataStore = try await makeStore()
        try await store.seedDefaults()
        #expect(try await store.categories().count == BuiltInCategory.allCases.count)
    }

    @Test("Duplicate built-ins from two devices merge into the oldest, keeping their expenses")
    func mergesDuplicates() async throws {
        let store: SwiftDataStore = try await makeStore()
        let original: ExpenseCategory = try await store.category(.groceries)

        // A copy seeded on another device, arriving later through iCloud.
        let context: ModelContext = ModelContext(store.modelContainer)
        let synced: CategoryEntity = CategoryEntity(
            name: "Groceries",
            symbolName: "cart",
            sortOrder: 1,
            builtIn: .groceries,
            createdAt: .now.addingTimeInterval(60)
        )
        let milk: ExpenseEntity = ExpenseEntity(category: synced)
        milk.amount = 3
        context.insert(synced)
        context.insert(milk)
        try context.save()
        #expect(try await store.categories().filter { $0.builtIn == .groceries }.count == 2)

        try await store.seedDefaults()

        let groceries: [ExpenseCategory] = try await store.categories().filter { $0.builtIn == .groceries }
        #expect(groceries.map(\.id) == [original.id])
        #expect(try await store.expense(id: milk.id)?.category.id == original.id)
    }

    // MARK: Custom categories

    @Test("A new category goes after the built-ins and before Other")
    func createOrder() async throws {
        let store: SwiftDataStore = try await makeStore()
        let pets: ExpenseCategory = try await store.createCategory(name: "  Pets  ", symbolName: "pawprint")

        #expect(pets.name == "Pets")
        #expect(!pets.isBuiltIn)
        #expect(try await store.categories().map(\.name).suffix(2) == ["Pets", "Other"])
    }

    @Test("Empty names are rejected", arguments: ["", "   ", "\n"])
    func rejectsEmptyName(name: String) async throws {
        let store: SwiftDataStore = try await makeStore()
        await #expect(throws: RepositoryError.emptyCategoryName) {
            try await store.createCategory(name: name, symbolName: "tag")
        }
    }

    @Test(
        "Names already in use are rejected, ignoring case and spaces",
        arguments: ["Groceries", "groceries", " FOOD & DINING ", "other"]
    )
    func rejectsDuplicateName(name: String) async throws {
        let store: SwiftDataStore = try await makeStore()
        await #expect(throws: RepositoryError.duplicateCategoryName) {
            try await store.createCategory(name: name, symbolName: "tag")
        }
    }

    @Test("A custom category can be renamed, but not to a name in use")
    func renameCustom() async throws {
        let store: SwiftDataStore = try await makeStore()
        let pets: ExpenseCategory = try await store.createCategory(name: "Pets", symbolName: "pawprint")

        #expect(try await store.renameCategory(pets.id, to: " Pet care ").name == "Pet care")
        #expect(try await store.renameCategory(pets.id, to: "PET CARE").name == "PET CARE")
        await #expect(throws: RepositoryError.duplicateCategoryName) {
            try await store.renameCategory(pets.id, to: "Travel")
        }
    }

    @Test("Built-ins can't be renamed or deleted")
    func builtInsAreFixed() async throws {
        let store: SwiftDataStore = try await makeStore()
        let travel: ExpenseCategory = try await store.category(.travel)

        await #expect(throws: RepositoryError.builtInCategoryCannotBeChanged) {
            try await store.renameCategory(travel.id, to: "Trips")
        }
        await #expect(throws: RepositoryError.builtInCategoryCannotBeChanged) {
            try await store.deleteCategory(travel.id)
        }
    }

    @Test("Deleting a category moves its expenses to Other")
    func deleteMovesExpensesToOther() async throws {
        let store: SwiftDataStore = try await makeStore()
        let pets: ExpenseCategory = try await store.createCategory(name: "Pets", symbolName: "pawprint")
        let food: Expense = try await store.save(
            ExpenseDraft(
                title: "Dog food",
                amount: 30,
                categoryID: pets.id
            )
        )
        let vet: Expense = try await store.save(
            ExpenseDraft(
                title: "Vet",
                amount: 120,
                categoryID: pets.id
            )
        )

        try await store.deleteCategory(pets.id)

        #expect(try await store.categories().contains { $0.id == pets.id } == false)
        let movedFood: Expense? = try await store.expense(id: food.id)
        let movedVet: Expense? = try await store.expense(id: vet.id)
        #expect(movedFood?.category.isOther == true)
        #expect(movedVet?.category.isOther == true)
        #expect(movedFood?.updatedAt == nil)
        #expect(movedVet?.updatedAt == nil)
    }

    @Test("Renaming a category sends both a categories and an expenses change")
    func renameNotifies() async throws {
        let store: SwiftDataStore = try await makeStore()
        let pets: ExpenseCategory = try await store.createCategory(name: "Pets", symbolName: "pawprint")
        var changes: AsyncStream<StoreChange>.Iterator = store.changes().makeAsyncIterator()

        try await store.renameCategory(pets.id, to: "Pet care")

        #expect(await changes.next() == .categories)
        #expect(await changes.next() == .expenses)
    }
}
