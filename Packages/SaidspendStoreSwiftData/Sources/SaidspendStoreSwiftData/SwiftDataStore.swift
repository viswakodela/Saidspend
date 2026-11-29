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
