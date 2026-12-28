import Foundation
import SwiftData
import Testing
@testable import SaidspendStoreSwiftData

@Suite("Schema migration")
struct SchemaMigrationTests {
    @Test
    func openingAVersion1Database_keepsItsExpensesAndCategories() throws {
        // Given
        let folder: URL = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.removeItem(at: folder)
        }
        let databaseURL: URL = folder.appending(path: "Saidspend.store")
        try saveMilkInVersion1(at: databaseURL)

        // When
        let sut: ModelContainer = try makeSUT(databaseURL: databaseURL)

        // Then
        let expenses: [ExpenseEntity] = try ModelContext(sut).fetch(FetchDescriptor<ExpenseEntity>())
        let milk: ExpenseEntity = try #require(expenses.first)
        #expect(expenses.count == 1)
        #expect(milk.title == "Milk")
        #expect(milk.amount == 3.5)
        #expect(milk.category?.name == "Groceries")
        #expect(milk.repeatingExpense == nil)
    }

    // MARK: - Helpers

    private func makeSUT(databaseURL: URL) throws -> ModelContainer {
        let schema: Schema = Schema(versionedSchema: SchemaV2.self)
        return try ModelContainer(
            for: schema,
            migrationPlan: SaidspendMigrationPlan.self,
            configurations: ModelConfiguration(
                schema: schema,
                url: databaseURL,
                cloudKitDatabase: .none
            )
        )
    }

    private func saveMilkInVersion1(at databaseURL: URL) throws {
        let schema: Schema = Schema(versionedSchema: SchemaV1.self)
        let container: ModelContainer = try ModelContainer(
            for: schema,
            configurations: ModelConfiguration(
                schema: schema,
                url: databaseURL,
                cloudKitDatabase: .none
            )
        )
        let context: ModelContext = ModelContext(container)
        let groceries: SchemaV1.CategoryEntity = SchemaV1.CategoryEntity()
        groceries.name = "Groceries"
        let milk: SchemaV1.ExpenseEntity = SchemaV1.ExpenseEntity()
        milk.title = "Milk"
        milk.amount = 3.5
        context.insert(groceries)
        context.insert(milk)
        milk.category = groceries
        try context.save()
    }
}
