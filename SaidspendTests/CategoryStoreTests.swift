import Foundation
import SwiftData
import Testing
@testable import Saidspend

@Suite("Category store")
struct CategoryStoreTests {
    // MARK: Seeding

    @Test("Seeding creates the nine built-ins in order, with Other last")
    func seedsDefaults() throws {
        let store = try TestStore()
        try store.categories.seedDefaults()

        let names = try store.categories.all().map(\.name)
        #expect(names == ["Food & Dining", "Groceries", "Transport", "Shopping", "Bills & Utilities", "Entertainment", "Health", "Travel", "Other"])
        #expect(try store.categories.all().allSatisfy(\.isBuiltIn))
    }

    @Test("Seeding again adds nothing")
    func seedingIsIdempotent() throws {
        let store = try TestStore()
        try store.categories.seedDefaults()
        try store.categories.seedDefaults()

        #expect(try store.categories.all().count == BuiltInCategory.allCases.count)
    }

    @Test("Duplicate built-ins from two devices merge into the oldest, keeping their expenses")
    func mergesDuplicates() throws {
        let store = try TestStore()
        try store.categories.seedDefaults()
        let original = try #require(try store.categories.all().first { $0.builtIn == .groceries })

        // Simulate the copy another device seeded, arriving later through iCloud.
        let synced = Category(name: "Groceries", sortOrder: 1, builtIn: .groceries)
        synced.createdAt = original.createdAt.addingTimeInterval(60)
        store.context.insert(synced)
        let expense = Expense(title: "Milk", amount: 3, category: synced)
        store.context.insert(expense)
        try store.context.save()

        try store.categories.seedDefaults()

        let groceries = try store.categories.all().filter { $0.builtIn == .groceries }
        #expect(groceries.count == 1)
        #expect(groceries.first === original)
        #expect(expense.category === original)
    }

    @Test("Other is recreated if it's missing")
    func recreatesOther() throws {
        let store = try TestStore()
        let other = try store.categories.other()
        #expect(other.isOther)
        #expect(other.sortOrder == Category.otherSortOrder)
    }

    // MARK: Custom categories

    @Test("A new category goes after the built-ins and before Other")
    func createOrder() throws {
        let store = try TestStore()
        try store.categories.seedDefaults()
        try store.categories.create(name: "  Pets  ", symbolName: "pawprint")

        let names = try store.categories.all().map(\.name)
        #expect(names.suffix(2) == ["Pets", "Other"])
        #expect(try store.categories.all().first { $0.name == "Pets" }?.isBuiltIn == false)
    }

    @Test("Empty names are rejected", arguments: ["", "   ", "\n"])
    func rejectsEmptyName(name: String) throws {
        let store = try TestStore()
        #expect(throws: CategoryStore.Failure.emptyName) {
            try store.categories.create(name: name)
        }
    }

    @Test("Names already in use are rejected, ignoring case and spaces", arguments: ["Groceries", "groceries", " FOOD & DINING ", "other"])
    func rejectsDuplicateName(name: String) throws {
        let store = try TestStore()
        try store.categories.seedDefaults()
        #expect(throws: CategoryStore.Failure.duplicateName) {
            try store.categories.create(name: name)
        }
    }

    @Test("A custom category can be renamed, but not to a name in use")
    func renameCustom() throws {
        let store = try TestStore()
        try store.categories.seedDefaults()
        let pets = try store.categories.create(name: "Pets")

        try store.categories.rename(pets, to: " Pet care ")
        #expect(pets.name == "Pet care")

        try store.categories.rename(pets, to: "PET CARE") // same category, new casing
        #expect(pets.name == "PET CARE")

        #expect(throws: CategoryStore.Failure.duplicateName) {
            try store.categories.rename(pets, to: "Travel")
        }
    }

    @Test("Built-ins can't be renamed or deleted")
    func builtInsAreFixed() throws {
        let store = try TestStore()
        try store.categories.seedDefaults()
        let travel = try #require(try store.categories.all().first { $0.builtIn == .travel })

        #expect(throws: CategoryStore.Failure.builtInCannotBeChanged) {
            try store.categories.rename(travel, to: "Trips")
        }
        #expect(throws: CategoryStore.Failure.builtInCannotBeChanged) {
            try store.categories.delete(travel)
        }
    }

    @Test("Deleting a category moves its expenses to Other")
    func deleteMovesExpensesToOther() throws {
        let store = try TestStore()
        try store.categories.seedDefaults()
        let pets = try store.categories.create(name: "Pets")
        let food = Expense(title: "Dog food", amount: 30, category: pets)
        let vet = Expense(title: "Vet", amount: 120, category: pets)
        store.context.insert(food)
        store.context.insert(vet)
        try store.context.save()

        try store.categories.delete(pets)

        let other = try store.categories.other()
        #expect(try store.categories.all().contains { $0.name == "Pets" } == false)
        #expect(food.category === other)
        #expect(vet.category === other)
        #expect(try store.freshFetch(FetchDescriptor<Expense>()).count == 2)
    }
}
