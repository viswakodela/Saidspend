import Foundation
import SwiftData
import SaidspendModels
import SaidspendRepository

extension SwiftDataStore {
    static let newestFirst: [SortDescriptor<ExpenseEntity>] = [
        SortDescriptor(\ExpenseEntity.date, order: .reverse),
        SortDescriptor(\ExpenseEntity.createdAt, order: .reverse),
    ]

    func expenseEntity(id: UUID) throws -> ExpenseEntity? {
        var descriptor: FetchDescriptor<ExpenseEntity> = FetchDescriptor<ExpenseEntity>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }

    func expenseEntities(in interval: DateInterval) throws -> [ExpenseEntity] {
        let start: Date = interval.start
        let end: Date = interval.end
        let descriptor: FetchDescriptor<ExpenseEntity> = FetchDescriptor<ExpenseEntity>(
            predicate: #Predicate { $0.date >= start && $0.date < end },
            sortBy: Self.newestFirst
        )
        return try modelContext.fetch(descriptor)
    }

    func newestExpenseEntity(before end: Date) throws -> ExpenseEntity? {
        var descriptor: FetchDescriptor<ExpenseEntity> = FetchDescriptor<ExpenseEntity>(
            predicate: #Predicate { $0.date < end },
            sortBy: Self.newestFirst
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }

    func allExpenseEntities() throws -> [ExpenseEntity] {
        try modelContext.fetch(FetchDescriptor(sortBy: Self.newestFirst))
    }

    func allCategoryEntities() throws -> [CategoryEntity] {
        let descriptor: FetchDescriptor<CategoryEntity> = FetchDescriptor<CategoryEntity>(
            sortBy: [SortDescriptor(\.sortOrder), SortDescriptor(\.name)]
        )
        return try modelContext.fetch(descriptor)
    }

    func categoryEntity(id: UUID) throws -> CategoryEntity? {
        var descriptor: FetchDescriptor<CategoryEntity> = FetchDescriptor<CategoryEntity>(predicate: #Predicate { $0.id == id })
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
        let key: String = BuiltInCategory.other.rawValue
        var descriptor: FetchDescriptor<CategoryEntity> = FetchDescriptor<CategoryEntity>(
            predicate: #Predicate { $0.builtInKey == key },
            sortBy: [SortDescriptor(\.createdAt)]
        )
        descriptor.fetchLimit = 1
        if let other = try modelContext.fetch(descriptor).first {
            return other
        }
        let other: CategoryEntity = CategoryEntity(.other)
        modelContext.insert(other)
        return other
    }

    func otherCategory() throws -> ExpenseCategory {
        ExpenseCategory(try otherEntity())
    }

    func map(_ entities: [ExpenseEntity]) throws -> [Expense] {
        let other: ExpenseCategory = try otherCategory()
        return entities.map { Expense($0, other: other) }
    }

    func validatedCategoryName(_ name: String, excluding category: CategoryEntity?) throws -> String {
        let categoryName: CategoryName = CategoryName(name)
        let existingNames: [String] = try allCategoryEntities()
            .filter { $0 !== category }
            .map(\.name)
        try categoryName.validate(against: existingNames)
        return categoryName.text
    }
}
