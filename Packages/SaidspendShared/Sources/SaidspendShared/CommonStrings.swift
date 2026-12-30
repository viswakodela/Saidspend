import Foundation

/// Texts that more than one module shows. The names Xcode generates from a String Catalog
/// are private to their package, so this makes them public.
public enum CommonStrings {
    /// "Today".
    public static var expenseDayToday: LocalizedStringResource {
        .expenseDayToday
    }
    /// "−$42.50", from an amount already written with its currency.
    public static func expenseAmountSpent(_ amount: String) -> LocalizedStringResource {
        .expenseAmountSpent(amount)
    }

    /// The alert when deleting an expense fails.
    public static var expensesDeleteErrorTitle: LocalizedStringResource {
        .expensesDeleteErrorTitle
    }

    /// The question before deleting an expense that repeats.
    public static var repeatingDeleteTitle: LocalizedStringResource {
        .repeatingDeleteTitle
    }

    /// The cancel button of the questions about expenses that repeat.
    public static var repeatingCancel: LocalizedStringResource {
        .repeatingCancel
    }
}
