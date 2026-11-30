import Foundation
import SwiftData
import SaidspendRepository

extension SwiftDataStore {
    static let newestFirst = [
        SortDescriptor(\ExpenseEntity.date, order: .reverse),
        SortDescriptor(\ExpenseEntity.createdAt, order: .reverse),
    ]

    func expenseEntity(id: UUID) throws -> ExpenseEntity? {
        var descriptor = FetchDescriptor<ExpenseEntity>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }

    func expenseEntities(in interval: DateInterval) throws -> [ExpenseEntity] {
        let start = interval.start
        let end = interval.end
        let descriptor = FetchDescriptor<ExpenseEntity>(
            predicate: #Predicate { $0.date >= start && $0.date < end },
            sortBy: Self.newestFirst
        )
        return try modelContext.fetch(descriptor)
    }

    func allExpenseEntities() throws -> [ExpenseEntity] {
        try modelContext.fetch(FetchDescriptor(sortBy: Self.newestFirst))
    }

    func allCategoryEntities() throws -> [CategoryEntity] {
        let descriptor = FetchDescriptor<CategoryEntity>(
            sortBy: [SortDescriptor(\.sortOrder), SortDescriptor(\.name)]
        )
        return try modelContext.fetch(descriptor)
    }

    func categoryEntity(id: UUID) throws -> CategoryEntity? {
        var descriptor = FetchDescriptor<CategoryEntity>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }

    // No category, or one deleted since the draft was made, means Other.
    func categoryEntity(forDraft id: UUID?) throws -> CategoryEntity {
        if let id, let category = try categoryEntity(id: id) {
            return category
        }
        return try otherEntity()
    }

    func otherEntity() throws -> CategoryEntity {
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

    func otherCategory() throws -> ExpenseCategory {
        ExpenseCategory(try otherEntity())
    }

    func map(_ entities: [ExpenseEntity]) throws -> [Expense] {
        let other = try otherCategory()
        return entities.map { Expense($0, other: other) }
    }

    func validatedCategoryName(_ name: String, excluding category: CategoryEntity?) throws -> String {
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
