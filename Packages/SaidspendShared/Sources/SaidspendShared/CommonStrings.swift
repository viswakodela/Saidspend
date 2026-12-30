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

    // MARK: - Forms

    /// "What".
    public static var fieldWhat: LocalizedStringResource {
        .fieldWhat
    }

    /// "Amount".
    public static var fieldAmount: LocalizedStringResource {
        .fieldAmount
    }

    /// "0".
    public static var amountPlaceholder: LocalizedStringResource {
        .amountPlaceholder
    }

    /// "Where".
    public static var fieldWhere: LocalizedStringResource {
        .fieldWhere
    }

    /// "Date".
    public static var fieldDate: LocalizedStringResource {
        .fieldDate
    }

    /// "New Category…"
    public static var newCategory: LocalizedStringResource {
        .newCategory
    }

    /// "Keep Editing".
    public static var keepEditing: LocalizedStringResource {
        .keepEditing
    }

    /// "Discard".
    public static var discard: LocalizedStringResource {
        .discard
    }

    /// "What you’ve entered won’t be saved."
    public static var enteredTextWontBeSaved: LocalizedStringResource {
        .enteredTextWontBeSaved
    }

    /// "Discard changes?"
    public static var discardChangesTitle: LocalizedStringResource {
        .discardChangesTitle
    }

    /// "Your changes won’t be saved."
    public static var changesWontBeSaved: LocalizedStringResource {
        .changesWontBeSaved
    }

    /// "Couldn’t save your changes".
    public static var couldntSaveChanges: LocalizedStringResource {
        .couldntSaveChanges
    }

    /// "Please try again."
    public static var pleaseTryAgain: LocalizedStringResource {
        .pleaseTryAgain
    }
}
