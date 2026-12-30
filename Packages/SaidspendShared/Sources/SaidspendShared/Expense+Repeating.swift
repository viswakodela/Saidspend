import Foundation
import SaidspendModels
import SaidspendRepository

extension Expense {
    public var displayName: String {
        firstName(title: title, place: place, category: category)
    }
}

extension RepeatingExpense {
    public var displayName: String {
        firstName(title: title, place: place, category: category)
    }
}

// What, then Where, then the category, so an expense saved without a
// name still reads as something specific.
private func firstName(
    title: String,
    place: String,
    category: ExpenseCategory
) -> String {
    if !title.isEmpty {
        return title
    }
    if !place.isEmpty {
        return place
    }
    return category.name
}

extension RepeatFrequency {
    /// "Every month"
    public var name: String {
        switch self {
        case .everyWeek:
            String(localized: .repeatEveryWeek)
        case .everyTwoWeeks:
            String(localized: .repeatEveryTwoWeeks)
        case .everyMonth:
            String(localized: .repeatEveryMonth)
        case .everyThreeMonths:
            String(localized: .repeatEveryThreeMonths)
        case .everyYear:
            String(localized: .repeatEveryYear)
        }
    }

    /// "Rent repeats every month."
    public func sentence(for name: String) -> String {
        switch self {
        case .everyWeek:
            String(localized: .repeatingEveryWeek(name))
        case .everyTwoWeeks:
            String(localized: .repeatingEveryTwoWeeks(name))
        case .everyMonth:
            String(localized: .repeatingEveryMonth(name))
        case .everyThreeMonths:
            String(localized: .repeatingEveryThreeMonths(name))
        case .everyYear:
            String(localized: .repeatingEveryYear(name))
        }
    }
}

extension ExpenseRepository {
    /// What this expense repeats as, or nil when it doesn't repeat.
    public func repeatingExpense(of expense: Expense) async throws -> RepeatingExpense? {
        guard let id = expense.repeatingExpenseID else {
            return nil
        }
        return try await repeatingExpense(id: id)
    }
}
