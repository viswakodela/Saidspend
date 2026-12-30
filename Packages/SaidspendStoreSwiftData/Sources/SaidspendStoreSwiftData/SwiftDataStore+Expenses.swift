import Foundation
import SwiftData
import SaidspendModels
import SaidspendRepository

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
        let candidates: [ExpenseEntity] = try interval.map(expenseEntities(in:)) ?? allExpenseEntities()
        let query: String = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let otherID: UUID = try otherEntity().id
        let matches: [ExpenseEntity] = candidates.filter { expense in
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

    public func hasExpenses() async throws -> Bool {
        var descriptor: FetchDescriptor<ExpenseEntity> = FetchDescriptor<ExpenseEntity>()
        descriptor.fetchLimit = 1
        return try modelContext.fetchCount(descriptor) > 0
    }

    // Steps back one day with expenses at a time, so it never loads the whole history.
    public func hasExpenses(onMoreThan dayCount: Int, daysBefore end: Date) async throws -> Bool {
        var end: Date = end
        for _ in 0...dayCount {
            guard let newest = try newestExpenseEntity(before: end) else {
                return false
            }
            end = Calendar.current.startOfDay(for: newest.date)
        }
        return true
    }

    public func oldestExpenseDate() async throws -> Date? {
        var descriptor: FetchDescriptor<ExpenseEntity> = FetchDescriptor<ExpenseEntity>(sortBy: [SortDescriptor(\ExpenseEntity.date)])
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first?.date
    }

    public func totalsByCurrency(before end: Date, categoryID: ExpenseCategory.ID?) async throws -> [String: Decimal] {
        let otherID: UUID = try otherEntity().id
        let descriptor: FetchDescriptor<ExpenseEntity> = FetchDescriptor<ExpenseEntity>(predicate: #Predicate { $0.date < end })
        var totals: [String: Decimal] = [:]
        for expense in try modelContext.fetch(descriptor) {
            if let categoryID, (expense.category?.id ?? otherID) != categoryID {
                continue
            }
            totals[expense.currencyCode, default: 0] += expense.amount
        }
        return totals
    }

    public func dailyTotals(in interval: DateInterval, currencyCode: String) async throws -> [DailyTotal] {
        let calendar: Calendar = Calendar.current
        let expenses: [ExpenseEntity] = try expenseEntities(in: interval).filter { $0.currencyCode == currencyCode }
        return Dictionary(grouping: expenses) { calendar.startOfDay(for: $0.date) }
            .map { day, expenses in
                DailyTotal(day: day, total: expenses.reduce(0) { $0 + $1.amount })
            }
            .sorted { $0.day < $1.day }
    }

    public func categoryTotals(in interval: DateInterval, currencyCode: String) async throws -> [CategoryTotal] {
        let other: CategoryEntity = try otherEntity()
        let expenses: [ExpenseEntity] = try expenseEntities(in: interval).filter { $0.currencyCode == currencyCode }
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
        let since: Date = Date.now.addingTimeInterval(-Self.duplicateWindow)
        let place: String = draft.place.trimmingCharacters(in: .whitespacesAndNewlines)
        let descriptor: FetchDescriptor<ExpenseEntity> = FetchDescriptor<ExpenseEntity>(predicate: #Predicate { $0.createdAt >= since })
        let matches: [ExpenseEntity] = try modelContext.fetch(descriptor).filter {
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
        let entity: ExpenseEntity = ExpenseEntity(category: nil)
        entity.apply(draft, category: try categoryEntity(forDraft: draft.categoryID))
        modelContext.insert(entity)
        if let schedule = draft.repeatSchedule {
            let repeating: RepeatingExpenseEntity = RepeatingExpenseEntity(repeating: entity, schedule: schedule)
            modelContext.insert(repeating)
            repeating.category = entity.category
            entity.repeatingExpense = repeating
            addDueExpenses(for: repeating, asOf: .now)
            try commit(.expenses, .repeatingExpenses)
        } else {
            try commit(.expenses)
        }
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
        if let repeating = entity.repeatingExpense {
            // Moving the one in Upcoming to today or earlier shows the one after it right away.
            addDueExpenses(for: repeating, asOf: .now)
            try commit(.expenses, .repeatingExpenses)
        } else {
            try commit(.expenses)
        }
        return Expense(entity, other: try otherCategory())
    }

    @discardableResult
    public func delete(_ id: Expense.ID) async throws -> Expense {
        guard let entity = try expenseEntity(id: id) else {
            throw RepositoryError.notFound
        }
        let deleted: Expense = Expense(entity, other: try otherCategory())
        let repeating: RepeatingExpenseEntity? = entity.repeatingExpense
        modelContext.delete(entity)
        if let repeating {
            // Deleting the one in Upcoming shows the one after it right away.
            addDueExpenses(for: repeating, asOf: .now)
            try commit(.expenses, .repeatingExpenses)
        } else {
            try commit(.expenses)
        }
        lastDeleted = .one(deleted)
        return deleted
    }

    public func lastDeletedExpense() async -> DeletedExpense? {
        lastDeleted
    }

    public func restore(_ expense: Expense) async throws {
        lastDeleted = nil
        guard try expenseEntity(id: expense.id) == nil else {
            return
        }
        let entity: ExpenseEntity = try insertAgain(expense)
        guard let repeatingExpenseID = expense.repeatingExpenseID,
              let repeating = try repeatingExpenseEntity(id: repeatingExpenseID) else {
            try commit(.expenses)
            return
        }
        entity.repeatingExpense = repeating
        if entity.date > .now {
            keepOnlyTheNextUpcoming(of: repeating, asOf: .now)
        }
        try commit(.expenses, .repeatingExpenses)
    }

    public func deleteAll() async throws {
        for expense in try allExpenseEntities() {
            modelContext.delete(expense)
        }
        for repeating in try modelContext.fetch(FetchDescriptor<RepeatingExpenseEntity>()) {
            modelContext.delete(repeating)
        }
        for category in try allCategoryEntities() where !category.isBuiltIn {
            modelContext.delete(category)
        }
        try commit(.expenses, .categories, .repeatingExpenses)
        lastDeleted = nil
    }

    // Puts a deleted expense back exactly as it was. The caller links it to its repeating
    // expense and saves.
    func insertAgain(_ expense: Expense) throws -> ExpenseEntity {
        let entity: ExpenseEntity = ExpenseEntity(
            id: expense.id,
            category: nil,
            createdAt: expense.createdAt
        )
        var draft: ExpenseDraft = ExpenseDraft(editing: expense)
        draft.categoryID = expense.category.id
        entity.apply(draft, category: try categoryEntity(forDraft: draft.categoryID))
        entity.updatedAt = expense.updatedAt
        modelContext.insert(entity)
        return entity
    }
}
