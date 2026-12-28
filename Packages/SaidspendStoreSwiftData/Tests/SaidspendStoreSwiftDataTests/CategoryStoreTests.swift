import Foundation
import SwiftData
import Testing
import SaidspendRepository
@testable import SaidspendStoreSwiftData

@Suite("Categories")
struct CategoryStoreTests {
    // MARK: - Seeding

    @Test
    func seedDefaults_createsNineBuiltInsWithOtherLast() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT(seeded: false)

        // When
        try await sut.seedDefaults()

        // Then
        let categories: [ExpenseCategory] = try await sut.categories()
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

    @Test
    func seedDefaults_addsNothing_whenAlreadySeeded() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()

        // When
        try await sut.seedDefaults()

        // Then
        #expect(try await sut.categories().count == BuiltInCategory.allCases.count)
    }

    @Test
    func seedDefaults_mergesDuplicateBuiltInsIntoTheOldest() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let original: ExpenseCategory = try await sut.category(.groceries)
        // A copy seeded on another device, arriving later through iCloud.
        let context: ModelContext = ModelContext(sut.modelContainer)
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
        try #require(try await sut.categories().filter { $0.builtIn == .groceries }.count == 2)

        // When
        try await sut.seedDefaults()

        // Then
        let groceries: [ExpenseCategory] = try await sut.categories().filter { $0.builtIn == .groceries }
        #expect(groceries.map(\.id) == [original.id])
        #expect(try await sut.expense(id: milk.id)?.category.id == original.id)
    }

    // MARK: - Custom categories

    @Test
    func createCategory_trimsTheNameAndPlacesItBeforeOther() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()

        // When
        let pets: ExpenseCategory = try await sut.createCategory(name: "  Pets  ", symbolName: "pawprint")

        // Then
        #expect(pets.name == "Pets")
        #expect(!pets.isBuiltIn)
        #expect(try await sut.categories().map(\.name).suffix(2) == ["Pets", "Other"])
    }

    @Test(arguments: ["", "   ", "\n"])
    func createCategory_throws_whenNameIsEmpty(name: String) async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()

        // When / Then
        await #expect(throws: RepositoryError.emptyCategoryName) {
            try await sut.createCategory(name: name, symbolName: "tag")
        }
    }

    @Test
    func createCategory_throws_whenNameIsTooLong() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let name: String = String(repeating: "a", count: CategoryName.maximumLength + 1)

        // When / Then
        await #expect(throws: RepositoryError.categoryNameTooLong) {
            try await sut.createCategory(name: name, symbolName: "tag")
        }
    }

    @Test(arguments: ["Groceries", "groceries", " FOOD & DINING ", "Food and Dining", "other"])
    func createCategory_throws_whenNameCountsAsOneInUse(name: String) async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()

        // When / Then
        await #expect(throws: RepositoryError.duplicateCategoryName) {
            try await sut.createCategory(name: name, symbolName: "tag")
        }
    }

    @Test
    func renameCategory_trimsTheNewName() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let pets: ExpenseCategory = try await sut.createCategory(name: "Pets", symbolName: "pawprint")

        // When
        let renamed: ExpenseCategory = try await sut.renameCategory(pets.id, to: " Pet care ")

        // Then
        #expect(renamed.name == "Pet care")
    }

    @Test
    func renameCategory_allowsChangingTheCaseOfItsOwnName() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let petCare: ExpenseCategory = try await sut.createCategory(name: "Pet care", symbolName: "pawprint")

        // When
        let renamed: ExpenseCategory = try await sut.renameCategory(petCare.id, to: "PET CARE")

        // Then
        #expect(renamed.name == "PET CARE")
    }

    @Test
    func renameCategory_throws_whenNameIsInUse() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let pets: ExpenseCategory = try await sut.createCategory(name: "Pets", symbolName: "pawprint")

        // When / Then
        await #expect(throws: RepositoryError.duplicateCategoryName) {
            try await sut.renameCategory(pets.id, to: "Travel")
        }
    }

    @Test
    func renameCategory_throws_whenCategoryIsBuiltIn() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let travel: ExpenseCategory = try await sut.category(.travel)

        // When / Then
        await #expect(throws: RepositoryError.builtInCategoryCannotBeChanged) {
            try await sut.renameCategory(travel.id, to: "Trips")
        }
    }

    @Test
    func deleteCategory_throws_whenCategoryIsBuiltIn() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let travel: ExpenseCategory = try await sut.category(.travel)

        // When / Then
        await #expect(throws: RepositoryError.builtInCategoryCannotBeChanged) {
            try await sut.deleteCategory(travel.id)
        }
    }

    @Test
    func deleteCategory_movesItsExpensesToOther() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let pets: ExpenseCategory = try await sut.createCategory(name: "Pets", symbolName: "pawprint")
        let food: Expense = try await sut.save(
            ExpenseDraft(
                title: "Dog food",
                amount: 30,
                categoryID: pets.id
            )
        )
        let vet: Expense = try await sut.save(
            ExpenseDraft(
                title: "Vet",
                amount: 120,
                categoryID: pets.id
            )
        )

        // When
        try await sut.deleteCategory(pets.id)

        // Then
        #expect(try await sut.categories().contains { $0.id == pets.id } == false)
        let movedFood: Expense? = try await sut.expense(id: food.id)
        let movedVet: Expense? = try await sut.expense(id: vet.id)
        #expect(movedFood?.category.isOther == true)
        #expect(movedVet?.category.isOther == true)
        #expect(movedFood?.updatedAt == nil)
        #expect(movedVet?.updatedAt == nil)
    }

    // MARK: - Change stream

    @Test
    func renameCategory_sendsOneChangeForCategoriesAndExpenses() async throws {
        // Given
        let sut: SwiftDataStore = try await makeSUT()
        let pets: ExpenseCategory = try await sut.createCategory(name: "Pets", symbolName: "pawprint")
        var changes: AsyncStream<Set<StoreChange>>.Iterator = await sut.changes().makeAsyncIterator()

        // When
        try await sut.renameCategory(pets.id, to: "Pet care")

        // Then
        #expect(await changes.next() == [.categories, .expenses])
    }
}
