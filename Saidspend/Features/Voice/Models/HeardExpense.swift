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

@available(iOS 26, *)
extension HeardExpense {
    /// The confirm card's expense for one the model heard. The amount is worked out from
    /// the words (and left empty for a refund); until #34 does dates and categories, the date
    /// is today. For example, what "dinner", amount "forty-two fifty" and place "Sakura Sushi"
    /// give title "Dinner", amount 42.50 and place "Sakura Sushi".
    init(
        spokenExpense: SpokenExpense,
        spokenText: String
    ) {
        let amount: Decimal? = SpokenAmount.isRefundOrIncome(in: spokenText)
            ? nil
            : SpokenAmount.value(in: spokenExpense.amount ?? "")
        self.init(draft: ExpenseDraft(
            title: Self.capitalizingFirstLetter(of: spokenExpense.what),
            amount: amount,
            place: spokenExpense.place?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "",
            source: .voice,
            spokenText: spokenText
        ))
    }

    // MARK: - Helpers

    // "dinner at home" → "Dinner at home"
    private static func capitalizingFirstLetter(of text: String) -> String {
        let trimmed: String = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let first = trimmed.first else {
            return trimmed
        }
        return first.uppercased() + trimmed.dropFirst()
    }
}
