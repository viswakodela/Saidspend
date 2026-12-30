import Foundation
import SwiftData
import SaidspendModels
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
    public func updateCategory(
        _ id: ExpenseCategory.ID,
        name: String,
        symbolName: String
    ) async throws -> ExpenseCategory {
        guard let category = try categoryEntity(id: id) else {
            throw RepositoryError.notFound
        }
        guard !category.isBuiltIn else {
            throw RepositoryError.builtInCategoryCannotBeChanged
        }
        category.name = try validatedCategoryName(name, excluding: category)
        category.symbolName = symbolName
        // Expenses carry a copy of their category, so they need refreshing too.
        try commit(.categories, .expenses)
        return ExpenseCategory(category)
    }

    public func expenseCount(inCategory id: ExpenseCategory.ID) async throws -> Int {
        let descriptor: FetchDescriptor<ExpenseEntity> = FetchDescriptor<ExpenseEntity>(
            predicate: #Predicate { $0.category?.id == id }
        )
        return try modelContext.fetchCount(descriptor)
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
        for repeating in category.repeatingExpenses ?? [] {
            repeating.category = other
        }
        modelContext.delete(category)
        try commit(.categories, .expenses, .repeatingExpenses)
    }

    /// Makes sure every built-in category exists exactly once. Runs on every launch;
    /// when everything is already in place, it changes and saves nothing.
    ///
    /// For example:
    /// - Fresh install: the store is empty, so all built-ins are added.
    /// - An update adds a new built-in, say Pets: only Pets is added.
    /// - iPhone and iPad each made a Food & Dining, and sync brought both together:
    ///   they're merged into one (see `mergeDuplicateBuiltIns()`).
    public func seedDefaults() async throws {
        let existing: Set<String> = Set(try allCategoryEntities().compactMap(\.builtInKey))
        for builtIn in BuiltInCategory.allCases where !existing.contains(builtIn.rawValue) {
            modelContext.insert(CategoryEntity(builtIn))
        }
        try mergeDuplicateBuiltIns()
        try commit(.categories, .expenses, .repeatingExpenses)
    }

    /// Leaves exactly one copy of each built-in category.
    ///
    /// For example: the iPhone's Food & Dining holds "Pizza, $18", and the iPad's
    /// Food & Dining holds "Coffee, $5". Once sync brings them together, the older
    /// copy is kept, the coffee moves into it, and the empty copy is deleted. You
    /// end up with one Food & Dining holding both.
    ///
    /// Copies are matched by `builtInKey`, so custom categories are never touched.
    /// Ties on `createdAt` go to the lower `id`, so every device keeps the same copy.
    /// It doesn't save; the caller does, with `commit`.
    func mergeDuplicateBuiltIns() throws {
        // Each built-in's key, with every copy of it in the store.
        // For example: ["foodAndDining": [iPhone's copy, iPad's copy], "travel": [one copy]].
        var copiesByKey: [String: [CategoryEntity]] = [:]
        for category in try allCategoryEntities() {
            // Custom categories have no key, so they're skipped.
            guard let key = category.builtInKey else {
                continue
            }
            copiesByKey[key, default: []].append(category)
        }
        // Only built-ins with more than one copy need merging.
        for copies in copiesByKey.values where copies.count > 1 {
            // Oldest first. Ties go to the lower id, so every device sorts the same way.
            let sorted: [CategoryEntity] = copies.sorted { ($0.createdAt, $0.id.uuidString) < ($1.createdAt, $1.id.uuidString) }
            // The first copy is kept; every later one is a duplicate.
            for duplicate in sorted.dropFirst() {
                // Move the duplicate's expenses, such as "Coffee, $5", onto the kept copy.
                for expense in duplicate.expenses ?? [] {
                    expense.category = sorted[0]
                }
                for repeating in duplicate.repeatingExpenses ?? [] {
                    repeating.category = sorted[0]
                }
                // Now empty, the duplicate can go.
                modelContext.delete(duplicate)
            }
        }
    }
}
