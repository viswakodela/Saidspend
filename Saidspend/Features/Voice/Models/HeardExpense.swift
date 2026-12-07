import Foundation
import SaidspendRepository

/// One expense picked out of what was said, as the confirm card shows and edits it.
struct HeardExpense: Identifiable, Equatable {
    let id: UUID

    var draft: ExpenseDraft

    /// What the amount field shows, typed with the locale's decimal separator.
    /// Changing it updates the draft's amount.
    var amountText: String {
        didSet {
            draft.amount = Decimal(string: amountText, locale: Locale.current)
        }
    }

    /// The date as it was said, such as "on Tuesday", for the "Date from …" line.
    /// Nil when no date was said and the expense is dated today.
    let datePhrase: String?

    /// False when no amount was heard, so the card asks for one.
    let wasAmountHeard: Bool

    init(
        id: UUID = UUID(),
        draft: ExpenseDraft,
        datePhrase: String? = nil
    ) {
        self.id = id
        self.draft = draft
        self.datePhrase = datePhrase
        let fractionDigits: Int = draft.currencyFractionDigits
        amountText = draft.amount.map { amount in
            amount.formatted(.number.grouping(.never).precision(.fractionLength(fractionDigits)))
        } ?? ""
        wasAmountHeard = draft.amount != nil
    }
}
