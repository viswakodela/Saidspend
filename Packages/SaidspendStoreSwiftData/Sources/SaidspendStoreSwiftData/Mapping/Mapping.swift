import SaidspendRepository

extension ExpenseCategory {
    init(_ entity: CategoryEntity) {
        self.init(
            id: entity.id,
            name: entity.name,
            symbolName: entity.symbolName,
            sortOrder: entity.sortOrder,
            builtIn: entity.builtIn
        )
    }
}

extension Expense {
    init(_ entity: ExpenseEntity, other: ExpenseCategory) {
        self.init(
            id: entity.id,
            title: entity.title,
            amount: entity.amount,
            currencyCode: entity.currencyCode,
            place: entity.place,
            date: entity.date,
            notes: entity.notes,
            category: entity.category.map(ExpenseCategory.init) ?? other,
            source: entity.source,
            spokenText: entity.spokenText,
            repeatingExpenseID: entity.repeatingExpense?.id,
            createdAt: entity.createdAt,
            updatedAt: entity.updatedAt
        )
    }
}

extension RepeatingExpense {
    // Nil when a newer app version saved a frequency this one doesn't know.
    init?(_ entity: RepeatingExpenseEntity, other: ExpenseCategory) {
        guard let frequency = entity.frequency else {
            return nil
        }
        self.init(
            id: entity.id,
            title: entity.title,
            amount: entity.amount,
            currencyCode: entity.currencyCode,
            place: entity.place,
            notes: entity.notes,
            category: entity.category.map(ExpenseCategory.init) ?? other,
            schedule: RepeatSchedule(frequency: frequency, endDate: entity.endDate),
            firstDate: entity.firstDate,
            addedCount: entity.addedCount,
            createdAt: entity.createdAt
        )
    }
}
