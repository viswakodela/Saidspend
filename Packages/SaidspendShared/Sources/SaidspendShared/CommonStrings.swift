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
    public static var manualEntryWhat: LocalizedStringResource {
        .manualEntryWhat
    }

    /// "Amount".
    public static var manualEntryAmount: LocalizedStringResource {
        .manualEntryAmount
    }

    /// "0".
    public static var manualEntryAmountPlaceholder: LocalizedStringResource {
        .manualEntryAmountPlaceholder
    }

    /// "Where".
    public static var manualEntryWhere: LocalizedStringResource {
        .manualEntryWhere
    }

    /// "Date".
    public static var manualEntryDate: LocalizedStringResource {
        .manualEntryDate
    }

    /// "New Category…"
    public static var manualEntryNewCategory: LocalizedStringResource {
        .manualEntryNewCategory
    }

    /// "Keep Editing".
    public static var manualEntryKeepEditing: LocalizedStringResource {
        .manualEntryKeepEditing
    }

    /// "Discard".
    public static var manualEntryDiscard: LocalizedStringResource {
        .manualEntryDiscard
    }

    /// "What you’ve entered won’t be saved."
    public static var manualEntryDiscardMessage: LocalizedStringResource {
        .manualEntryDiscardMessage
    }

    /// "Discard changes?"
    public static var expenseDetailDiscardTitle: LocalizedStringResource {
        .expenseDetailDiscardTitle
    }

    /// "Your changes won’t be saved."
    public static var expenseDetailDiscardMessage: LocalizedStringResource {
        .expenseDetailDiscardMessage
    }

    /// "Couldn’t save your changes".
    public static var expenseDetailSaveErrorTitle: LocalizedStringResource {
        .expenseDetailSaveErrorTitle
    }

    /// "Please try again."
    public static var expenseDetailSaveErrorMessage: LocalizedStringResource {
        .expenseDetailSaveErrorMessage
    }
}
