import Foundation
import SwiftData
import SaidspendRepository

extension SwiftDataStore: CategoryRepository {
    public func categories() async throws -> [ExpenseCategory] {
        try allCategoryEntities().map(ExpenseCategory.init)
    }

    @discardableResult
    public func createCategory(name: String, symbolName: String) async throws -> ExpenseCategory {
        let name: String = try validatedCategoryName(name, excluding: nil)
        let lastOrder: Int = try allCategoryEntities().filter { !$0.isOther }.map(\.sortOrder).max() ?? -1
        let category: CategoryEntity = CategoryEntity(
            name: name,
            symbolName: symbolName,
            sortOrder: lastOrder + 1
        )
        modelContext.insert(category)
        try commit(.categories)
        return ExpenseCategory(category)
    }

    @discardableResult
    public func renameCategory(_ id: ExpenseCategory.ID, to name: String) async throws -> ExpenseCategory {
        guard let category = try categoryEntity(id: id) else {
            throw RepositoryError.notFound
        }
        guard !category.isBuiltIn else {
            throw RepositoryError.builtInCategoryCannotBeChanged
        }
        category.name = try validatedCategoryName(name, excluding: category)
        // Expenses carry a copy of their category, so they need refreshing too.
        try commit(.categories, .expenses)
        return ExpenseCategory(category)
    }

    public func deleteCategory(_ id: ExpenseCategory.ID) async throws {
        guard let category = try categoryEntity(id: id) else {
            throw RepositoryError.notFound
        }
        guard !category.isBuiltIn else {
            throw RepositoryError.builtInCategoryCannotBeChanged
        }
        let other: CategoryEntity = try otherEntity()
        for expense in category.expenses ?? [] {
            expense.category = other
        }
        modelContext.delete(category)
        try commit(.categories, .expenses)
    }

    public func seedDefaults() async throws {
        let existing: Set<String> = Set(try allCategoryEntities().compactMap(\.builtInKey))
        for builtIn in BuiltInCategory.allCases where !existing.contains(builtIn.rawValue) {
            modelContext.insert(CategoryEntity(builtIn))
        }
        try mergeDuplicateBuiltIns()
        try commit(.categories, .expenses)
    }

    // With iCloud sync, every device seeds the defaults. Keep the oldest copy of
    // each built-in and move the others' expenses onto it.
    func mergeDuplicateBuiltIns() throws {
        var copiesByKey: [String: [CategoryEntity]] = [:]
        for category in try allCategoryEntities() {
            guard let key = category.builtInKey else {
                continue
            }
            copiesByKey[key, default: []].append(category)
        }
        for copies in copiesByKey.values where copies.count > 1 {
            let sorted: [CategoryEntity] = copies.sorted { ($0.createdAt, $0.id.uuidString) < ($1.createdAt, $1.id.uuidString) }
            for duplicate in sorted.dropFirst() {
                for expense in duplicate.expenses ?? [] {
                    expense.category = sorted[0]
                }
                modelContext.delete(duplicate)
            }
        }
    }
}
