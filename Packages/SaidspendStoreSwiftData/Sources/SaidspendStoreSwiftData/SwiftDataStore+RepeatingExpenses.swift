import Foundation
import SwiftData
import SaidspendModels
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

    public func repeatingExpenses(asOf date: Date) async throws -> [UpcomingRepeatingExpense] {
        let other: ExpenseCategory = try otherCategory()
        return try modelContext.fetch(FetchDescriptor<RepeatingExpenseEntity>())
            .compactMap { entity -> UpcomingRepeatingExpense? in
                guard let repeatingExpense = RepeatingExpense(entity, other: other),
                      let next = nextExpense(of: entity, asOf: date) else {
                    return nil
                }
                return UpcomingRepeatingExpense(
                    repeatingExpense: repeatingExpense,
                    nextExpense: Expense(next, other: other)
                )
            }
            .sorted { first, second in
                (first.nextExpense.date, first.repeatingExpense.createdAt)
                    < (second.nextExpense.date, second.repeatingExpense.createdAt)
            }
    }

    public func laterExpenses(than id: Expense.ID) async throws -> [Expense] {
        guard let entity = try expenseEntity(id: id) else {
            throw RepositoryError.notFound
        }
        guard let repeating = entity.repeatingExpense else {
            return []
        }
        return try map(savedExpenses(of: repeating).filter { $0.date > entity.date })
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

// MARK: - Changing this and all later ones

extension SwiftDataStore {
    @discardableResult
    public func updateThisAndLater(_ id: Expense.ID, with draft: ExpenseDraft) async throws -> Expense {
        guard let entity = try expenseEntity(id: id) else {
            throw RepositoryError.notFound
        }
        guard draft.isComplete else {
            throw RepositoryError.incompleteDraft(missing: draft.missingFields)
        }
        guard let repeating = entity.repeatingExpense else {
            return try startRepeating(entity, with: draft)
        }
        let oldDate: Date = entity.date
        let later: [ExpenseEntity] = savedExpenses(of: repeating).filter { $0 !== entity && $0.date > oldDate }
        entity.apply(draft, category: try categoryEntity(forDraft: draft.categoryID))
        entity.updatedAt = .now
        if let schedule = draft.repeatSchedule {
            repeating.copyDetails(from: entity)
            for expense in later {
                expense.apply(repeating, on: expense.date)
                expense.category = repeating.category
                expense.updatedAt = .now
            }
            reschedule(
                repeating,
                from: entity,
                oldDate: oldDate,
                later: later,
                to: schedule
            )
        } else {
            stop(repeating, keeping: entity)
        }
        try commit(.expenses, .repeatingExpenses)
        return Expense(entity, other: try otherCategory())
    }

    @discardableResult
    public func deleteThisAndLater(_ id: Expense.ID) async throws -> DeletedRepeatingExpense {
        let other: ExpenseCategory = try otherCategory()
        guard let entity = try expenseEntity(id: id),
              let repeating = entity.repeatingExpense,
              let repeatingBefore = RepeatingExpense(repeating, other: other) else {
            throw RepositoryError.notFound
        }
        let saved: [ExpenseEntity] = savedExpenses(of: repeating)
        let thisAndLater: [ExpenseEntity] = saved.filter { $0.date >= entity.date }
        let earlier: [ExpenseEntity] = saved.filter { $0.date < entity.date }
        let deleted: DeletedRepeatingExpense = DeletedRepeatingExpense(
            repeatingExpense: repeatingBefore,
            expenses: thisAndLater.map { Expense($0, other: other) },
            earlierExpenseIDs: earlier.map(\.id)
        )
        for expense in thisAndLater {
            modelContext.delete(expense)
        }
        modelContext.delete(repeating)
        try commit(.expenses, .repeatingExpenses)
        lastDeleted = .thisAndLater(deleted)
        return deleted
    }

    public func restore(_ deleted: DeletedRepeatingExpense) async throws {
        lastDeleted = nil
        guard try repeatingExpenseEntity(id: deleted.repeatingExpense.id) == nil else {
            return
        }
        let repeating: RepeatingExpenseEntity = RepeatingExpenseEntity(restoring: deleted.repeatingExpense)
        modelContext.insert(repeating)
        repeating.category = try categoryEntity(forDraft: deleted.repeatingExpense.category.id)
        for expense in deleted.expenses where try expenseEntity(id: expense.id) == nil {
            try insertAgain(expense).repeatingExpense = repeating
        }
        for id in deleted.earlierExpenseIDs {
            try expenseEntity(id: id)?.repeatingExpense = repeating
        }
        try commit(.expenses, .repeatingExpenses)
    }

    public func stopRepeating(_ id: RepeatingExpense.ID) async throws {
        guard let repeating = try repeatingExpenseEntity(id: id) else {
            throw RepositoryError.notFound
        }
        stop(repeating, keeping: nil)
        try commit(.expenses, .repeatingExpenses)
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

    // The one in Upcoming. On its last day there's none, so today's own one stands in until the
    // day has passed.
    private func nextExpense(of repeating: RepeatingExpenseEntity, asOf date: Date) -> ExpenseEntity? {
        upcomingExpenses(of: repeating, asOf: date).first
            ?? savedExpenses(of: repeating).last { Calendar.current.isDate($0.date, inSameDayAs: date) }
    }

    // Upcoming shows only the next one, so any after it are removed, and added again when due.
    func keepOnlyTheNextUpcoming(of repeating: RepeatingExpenseEntity, asOf date: Date) {
        remove(Array(upcomingExpenses(of: repeating, asOf: date).dropFirst()), from: repeating)
    }

    // Makes a saved expense repeat from its next date on. Past dates aren't added, because the
    // user may have typed those expenses in already.
    private func startRepeating(_ entity: ExpenseEntity, with draft: ExpenseDraft) throws -> Expense {
        entity.apply(draft, category: try categoryEntity(forDraft: draft.categoryID))
        entity.updatedAt = .now
        if let schedule = draft.repeatSchedule {
            let repeating: RepeatingExpenseEntity = RepeatingExpenseEntity(repeating: entity, schedule: schedule)
            modelContext.insert(repeating)
            repeating.category = entity.category
            entity.repeatingExpense = repeating
            skipPastDates(of: repeating, asOf: .now)
            addDueExpenses(for: repeating, asOf: .now)
        }
        try commit(.expenses, .repeatingExpenses)
        return Expense(entity, other: try otherCategory())
    }

    // Counts the dates up to today as added, so they never are.
    private func skipPastDates(of repeating: RepeatingExpenseEntity, asOf date: Date) {
        while let nextDate = repeating.date(at: repeating.addedCount, calendar: .current), nextDate <= date {
            repeating.addedCount += 1
        }
    }

    // Takes back the last ones it added, as if it hadn't added them yet.
    private func remove(_ expenses: [ExpenseEntity], from repeating: RepeatingExpenseEntity) {
        for expense in expenses {
            modelContext.delete(expense)
        }
        repeating.addedCount = max(repeating.addedCount - expenses.count, 1)
    }

    private func stop(_ repeating: RepeatingExpenseEntity, keeping kept: ExpenseEntity?) {
        for expense in upcomingExpenses(of: repeating, asOf: .now) where expense !== kept {
            modelContext.delete(expense)
        }
        modelContext.delete(repeating)
    }

    /// Makes `expense` the first one of the new schedule, and moves the later ones to match.
    ///
    /// - A new date moves every later one. Rent moved from Sep 28 to Sep 25 also moves Oct 28 to
    ///   Oct 25, and so on.
    /// - A new frequency leaves the later ones up to today on their dates, since they're already
    ///   paid. Only the ones after today follow the new frequency.
    private func reschedule(
        _ repeating: RepeatingExpenseEntity,
        from expense: ExpenseEntity,
        oldDate: Date,
        later: [ExpenseEntity],
        to schedule: RepeatSchedule
    ) {
        let calendar: Calendar = Calendar.current
        let now: Date = .now
        if repeating.frequency != schedule.frequency {
            for laterExpense in later where laterExpense.date > now {
                modelContext.delete(laterExpense)
            }
            repeating.frequencyRawValue = schedule.frequency.rawValue
            repeating.firstDate = expense.date
            repeating.addedCount = 1
            skipPastDates(of: repeating, asOf: now)
        } else if expense.date != oldDate {
            let index: Int = repeating.index(closestTo: oldDate, calendar: calendar)
            let laterIndexes: [Int] = later.map { repeating.index(closestTo: $0.date, calendar: calendar) }
            repeating.firstDate = expense.date
            repeating.addedCount = max(repeating.addedCount - index, 1)
            for (laterExpense, laterIndex) in zip(later, laterIndexes) {
                let newIndex: Int = max(laterIndex - index, 1)
                laterExpense.date = repeating.date(at: newIndex, calendar: calendar) ?? laterExpense.date
            }
            keepOnlyTheNextUpcoming(of: repeating, asOf: now)
        }
        repeating.endDate = schedule.endDate.map { calendar.startOfDay(for: $0) }
        let endDate: Date = repeating.endDate ?? .distantFuture
        let afterTheEnd: [ExpenseEntity] = upcomingExpenses(of: repeating, asOf: now).filter { upcoming in
            upcoming !== expense && upcoming.date > endDate
        }
        remove(afterTheEnd, from: repeating)
        addDueExpenses(for: repeating, asOf: now)
    }
}
