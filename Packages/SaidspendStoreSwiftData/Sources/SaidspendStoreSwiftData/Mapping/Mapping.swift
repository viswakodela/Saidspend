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
