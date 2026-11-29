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

// MARK: - ExpenseRepository

extension SwiftDataStore: ExpenseRepository {
    public func expense(id: Expense.ID) async throws -> Expense? {
        guard let entity = try expenseEntity(id: id) else {
            return nil
        }
        return Expense(entity, other: try otherCategory())
    }

    public func expenses(in interval: DateInterval) async throws -> [Expense] {
        try map(try expenseEntities(in: interval))
    }

    public func search(
        _ text: String,
        in interval: DateInterval?,
        categoryID: ExpenseCategory.ID?
    ) async throws -> [Expense] {
        let candidates = try interval.map(expenseEntities(in:)) ?? allExpenseEntities()
        let query = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let otherID = try otherEntity().id
        let matches = candidates.filter { expense in
            if let categoryID, (expense.category?.id ?? otherID) != categoryID {
                return false
            }
            guard !query.isEmpty else {
                return true
            }
            return [expense.title, expense.place, expense.notes].contains { $0.localizedStandardContains(query) }
        }
        return try map(matches)
    }

    public func allExpenses() async throws -> [Expense] {
        try map(try allExpenseEntities())
    }

    public func dailyTotals(in interval: DateInterval, currencyCode: String) async throws -> [DailyTotal] {
        let calendar = Calendar.current
        let expenses = try expenseEntities(in: interval).filter { $0.currencyCode == currencyCode }
        return Dictionary(grouping: expenses) { calendar.startOfDay(for: $0.date) }
            .map { day, expenses in
                DailyTotal(day: day, total: expenses.reduce(0) { $0 + $1.amount })
            }
            .sorted { $0.day < $1.day }
    }

    public func categoryTotals(in interval: DateInterval, currencyCode: String) async throws -> [CategoryTotal] {
        let other = try otherEntity()
        let expenses = try expenseEntities(in: interval).filter { $0.currencyCode == currencyCode }
        return Dictionary(grouping: expenses) { $0.category ?? other }
            .map { category, expenses in
                CategoryTotal(
                    category: ExpenseCategory(category),
                    total: expenses.reduce(0) { $0 + $1.amount },
                    count: expenses.count
                )
            }
            .sorted { ($0.total, -$0.category.sortOrder) > ($1.total, -$1.category.sortOrder) }
    }

    public func possibleDuplicates(of draft: ExpenseDraft) async throws -> [Expense] {
        guard let amount = draft.amount else {
            return []
        }
        let since = Date.now.addingTimeInterval(-Self.duplicateWindow)
        let place = draft.place.trimmingCharacters(in: .whitespacesAndNewlines)
        let descriptor = FetchDescriptor<ExpenseEntity>(predicate: #Predicate { $0.createdAt >= since })
        let matches = try modelContext.fetch(descriptor).filter {
            $0.amount == amount
                && $0.currencyCode == draft.currencyCode
                && $0.place.compare(place, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
        }
        return try map(matches)
    }

    @discardableResult
    public func save(_ draft: ExpenseDraft) async throws -> Expense {
        guard draft.isComplete else {
            throw RepositoryError.incompleteDraft(missing: draft.missingFields)
        }
        let entity = ExpenseEntity(category: nil)
        entity.apply(draft, category: try categoryEntity(forDraft: draft.categoryID))
        modelContext.insert(entity)
        try commit(.expenses)
        return Expense(entity, other: try otherCategory())
    }

    @discardableResult
    public func update(_ id: Expense.ID, with draft: ExpenseDraft) async throws -> Expense {
        guard let entity = try expenseEntity(id: id) else {
            throw RepositoryError.notFound
        }
        guard draft.isComplete else {
            throw RepositoryError.incompleteDraft(missing: draft.missingFields)
        }
        entity.apply(draft, category: try categoryEntity(forDraft: draft.categoryID))
        entity.updatedAt = .now
        try commit(.expenses)
        return Expense(entity, other: try otherCategory())
    }

    @discardableResult
    public func delete(_ id: Expense.ID) async throws -> Expense {
        guard let entity = try expenseEntity(id: id) else {
            throw RepositoryError.notFound
        }
        let deleted = Expense(entity, other: try otherCategory())
        modelContext.delete(entity)
        try commit(.expenses)
        return deleted
    }

    public func restore(_ expense: Expense) async throws {
        guard try expenseEntity(id: expense.id) == nil else {
            return
        }
        let entity = ExpenseEntity(
            id: expense.id,
            category: nil,
            createdAt: expense.createdAt
        )
        var draft = ExpenseDraft(editing: expense)
        draft.categoryID = expense.category.id
        entity.apply(draft, category: try categoryEntity(forDraft: draft.categoryID))
        entity.updatedAt = expense.updatedAt
        modelContext.insert(entity)
        try commit(.expenses)
    }

    public func deleteAll() async throws {
        for expense in try allExpenseEntities() {
            modelContext.delete(expense)
        }
        for category in try allCategoryEntities() where !category.isBuiltIn {
            modelContext.delete(category)
        }
        try commit(.expenses, .categories)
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
