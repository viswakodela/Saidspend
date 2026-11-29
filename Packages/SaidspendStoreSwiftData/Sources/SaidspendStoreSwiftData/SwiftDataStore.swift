import Foundation
import SwiftData
import SaidspendRepository

@ModelActor
public actor SwiftDataStore {
    let broadcaster = ChangeBroadcaster()

    static let duplicateWindow: TimeInterval = 5 * 60
}

// MARK: - Creating

extension SwiftDataStore {
    public enum Storage: Sendable {
        case local
        case inMemory
    }

    public static func make(_ storage: Storage) throws -> SwiftDataStore {
        let schema = Schema(versionedSchema: SchemaV1.self)
        let configuration = switch storage {
        case .local:
            ModelConfiguration(
                "Saidspend",
                schema: schema,
                cloudKitDatabase: .none
            )
        case .inMemory:
            ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: true,
                cloudKitDatabase: .none
            )
        }
        let container = try ModelContainer(
            for: schema,
            migrationPlan: SaidspendMigrationPlan.self,
            configurations: configuration
        )
        return SwiftDataStore(modelContainer: container)
    }
}

// MARK: - StoreChanges

extension SwiftDataStore: StoreChanges {
    public nonisolated func changes() -> AsyncStream<StoreChange> {
        broadcaster.stream()
    }

    private func commit(_ changes: StoreChange...) throws {
        guard modelContext.hasChanges else {
            return
        }
        try modelContext.save()
        for change in changes {
            broadcaster.send(change)
        }
    }
}

// MARK: - CategoryRepository

extension SwiftDataStore: CategoryRepository {
    public func categories() async throws -> [ExpenseCategory] {
        try allCategoryEntities().map(ExpenseCategory.init)
    }

    @discardableResult
    public func createCategory(name: String, symbolName: String) async throws -> ExpenseCategory {
        let name = try validatedCategoryName(name, excluding: nil)
        let lastOrder = try allCategoryEntities().filter { !$0.isOther }.map(\.sortOrder).max() ?? -1
        let category = CategoryEntity(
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
        let other = try otherEntity()
        for expense in category.expenses ?? [] {
            expense.category = other
            expense.updatedAt = .now
        }
        modelContext.delete(category)
        try commit(.categories, .expenses)
    }

    public func seedDefaults() async throws {
        let existing = Set(try allCategoryEntities().compactMap(\.builtInKey))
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
            let sorted = copies.sorted { ($0.createdAt, $0.id.uuidString) < ($1.createdAt, $1.id.uuidString) }
            for duplicate in sorted.dropFirst() {
                for expense in duplicate.expenses ?? [] {
                    expense.category = sorted[0]
                }
                modelContext.delete(duplicate)
            }
        }
    }
}

// MARK: - Fetching helpers

extension SwiftDataStore {
    private static let newestFirst = [
        SortDescriptor(\ExpenseEntity.date, order: .reverse),
        SortDescriptor(\ExpenseEntity.createdAt, order: .reverse),
    ]

    private func expenseEntity(id: UUID) throws -> ExpenseEntity? {
        var descriptor = FetchDescriptor<ExpenseEntity>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }

    private func expenseEntities(in interval: DateInterval) throws -> [ExpenseEntity] {
        let start = interval.start
        let end = interval.end
        let descriptor = FetchDescriptor<ExpenseEntity>(
            predicate: #Predicate { $0.date >= start && $0.date < end },
            sortBy: Self.newestFirst
        )
        return try modelContext.fetch(descriptor)
    }

    private func allExpenseEntities() throws -> [ExpenseEntity] {
        try modelContext.fetch(FetchDescriptor(sortBy: Self.newestFirst))
    }

    private func allCategoryEntities() throws -> [CategoryEntity] {
        let descriptor = FetchDescriptor<CategoryEntity>(
            sortBy: [SortDescriptor(\.sortOrder), SortDescriptor(\.name)]
        )
        return try modelContext.fetch(descriptor)
    }

    private func categoryEntity(id: UUID) throws -> CategoryEntity? {
        var descriptor = FetchDescriptor<CategoryEntity>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }

    // No category, or one deleted since the draft was made, means Other.
    private func categoryEntity(forDraft id: UUID?) throws -> CategoryEntity {
        if let id, let category = try categoryEntity(id: id) {
            return category
        }
        return try otherEntity()
    }

    private func otherEntity() throws -> CategoryEntity {
        let key = BuiltInCategory.other.rawValue
        var descriptor = FetchDescriptor<CategoryEntity>(
            predicate: #Predicate { $0.builtInKey == key },
            sortBy: [SortDescriptor(\.createdAt)]
        )
        descriptor.fetchLimit = 1
        if let other = try modelContext.fetch(descriptor).first {
            return other
        }
        let other = CategoryEntity(.other)
        modelContext.insert(other)
        return other
    }

    private func otherCategory() throws -> ExpenseCategory {
        ExpenseCategory(try otherEntity())
    }

    private func map(_ entities: [ExpenseEntity]) throws -> [Expense] {
        let other = try otherCategory()
        return entities.map { Expense($0, other: other) }
    }

    private func validatedCategoryName(_ name: String, excluding category: CategoryEntity?) throws -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw RepositoryError.emptyCategoryName
        }
        let taken = try allCategoryEntities().contains {
            $0 !== category
                && $0.name.compare(trimmed, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
        }
        guard !taken else {
            throw RepositoryError.duplicateCategoryName
        }
        return trimmed
    }
}
