import Foundation
import SwiftData
import SaidspendRepository

extension SwiftDataStore {
    public func addDueRepeatingExpenses(asOf date: Date) async throws {
        for repeating in try modelContext.fetch(FetchDescriptor<RepeatingExpenseEntity>()) {
            addDueExpenses(for: repeating, asOf: date)
        }
        try commit(.expenses, .repeatingExpenses)
    }

    public func repeatingExpense(id: RepeatingExpense.ID) async throws -> RepeatingExpense? {
        guard let repeating = try repeatingExpenseEntity(id: id) else {
            return nil
        }
        return RepeatingExpense(repeating, other: try otherCategory())
    }

    /// Adds every expense that's due, then the next one after that, so Upcoming can show it.
    ///
    /// For example, a $45 phone bill repeats on the 28th, and the app was last opened in
    /// November. Opening it on Jan 5 adds Dec 28, which was missed, and Jan 28, the next one.
    /// If the user then deletes Jan 28, it adds Feb 28, so there's always a next one to show.
    ///
    /// It doesn't save; the caller does, with `commit`.
    func addDueExpenses(for repeating: RepeatingExpenseEntity, asOf date: Date) {
        let calendar: Calendar = Calendar.current
        var hasUpcoming: Bool = !upcomingExpenses(of: repeating, asOf: date).isEmpty
        while let lastAddedDate = repeating.date(at: repeating.addedCount - 1, calendar: calendar),
              lastAddedDate <= date || !hasUpcoming,
              let nextDate = repeating.date(at: repeating.addedCount, calendar: calendar),
              nextDate <= repeating.endDate ?? .distantFuture {
            let expense: ExpenseEntity = ExpenseEntity(category: repeating.category)
            expense.apply(repeating, on: nextDate)
            modelContext.insert(expense)
            expense.repeatingExpense = repeating
            repeating.addedCount += 1
            hasUpcoming = hasUpcoming || nextDate > date
        }
    }

    func repeatingExpenseEntity(id: UUID) throws -> RepeatingExpenseEntity? {
        var descriptor: FetchDescriptor<RepeatingExpenseEntity> = FetchDescriptor<RepeatingExpenseEntity>(
            predicate: #Predicate { $0.id == id }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }
}

// MARK: - Helpers

extension SwiftDataStore {
    // The ones it has added that haven't been deleted, oldest first.
    private func savedExpenses(of repeating: RepeatingExpenseEntity) -> [ExpenseEntity] {
        (repeating.expenses ?? [])
            .filter { !$0.isDeleted }
            .sorted { $0.date < $1.date }
    }

    private func upcomingExpenses(of repeating: RepeatingExpenseEntity, asOf date: Date) -> [ExpenseEntity] {
        savedExpenses(of: repeating).filter { $0.date > date }
    }

    // Upcoming shows only the next one, so any after it are removed, and added again when due.
    func keepOnlyTheNextUpcoming(of repeating: RepeatingExpenseEntity, asOf date: Date) {
        remove(Array(upcomingExpenses(of: repeating, asOf: date).dropFirst()), from: repeating)
    }

    // Takes back the last ones it added, as if it hadn't added them yet.
    private func remove(_ expenses: [ExpenseEntity], from repeating: RepeatingExpenseEntity) {
        for expense in expenses {
            modelContext.delete(expense)
        }
        repeating.addedCount = max(repeating.addedCount - expenses.count, 1)
    }
}
