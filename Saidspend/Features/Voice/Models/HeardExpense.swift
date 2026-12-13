import Foundation
import SaidspendRepository

/// One expense picked out of what was said, as the confirm card shows and edits it.
struct HeardExpense: Identifiable, Equatable {
    let id: UUID

    /// Picking a date on the card also fills in `date`.
    var draft: ExpenseDraft {
        didSet {
            if draft.date != oldValue.date {
                date = draft.date
            }
        }
    }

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

    /// The expense's date, or nil when one was said but couldn't be read, such as
    /// "November 31". The card then asks for a date, and Save waits for it.
    private(set) var date: Date?

    /// False when a date was said but couldn't be read. It stays false after the user chooses
    /// one, so the card doesn't say the chosen date came from the words.
    let wasDateRead: Bool

    /// True when the card can save it: every needed field is filled in, the date included.
    var isComplete: Bool {
        draft.isComplete && !isDateMissing
    }

    /// True while What is empty, so the card shows an error for it.
    var isTitleMissing: Bool {
        draft.missingFields.contains(.title)
    }

    /// True while the amount is empty or zero, so the card shows an error for it.
    var isAmountMissing: Bool {
        draft.missingFields.contains(.amount)
    }

    /// True while a date that couldn't be read hasn't been chosen yet.
    var isDateMissing: Bool {
        date == nil
    }

    init(
        id: UUID = UUID(),
        draft: ExpenseDraft,
        datePhrase: String? = nil,
        wasDateRead: Bool = true
    ) {
        self.id = id
        self.draft = draft
        self.datePhrase = datePhrase
        self.wasDateRead = wasDateRead
        date = wasDateRead ? draft.date : nil
        let fractionDigits: Int = draft.currencyFractionDigits
        amountText = draft.amount.map { amount in
            amount.formatted(.number.grouping(.never).precision(.fractionLength(fractionDigits)))
        } ?? ""
        wasAmountHeard = draft.amount != nil
    }

    /// Sets the date the user chose on the card, even when it's the day the draft already had.
    mutating func choose(date: Date) {
        draft.date = date
        self.date = date
    }
}

@available(iOS 26, *)
extension HeardExpense {
    /// The confirm card's expense for one the model heard. The amount and date are worked out
    /// from the words (a refund leaves the amount empty); until #34 does categories, every
    /// expense goes to Other. `now` is when the user started speaking: "yesterday" counts back
    /// from it, and it's the date when none was said. A date that can't be read leaves `date` nil.
    /// For example, what "dinner", amount "forty-two fifty", date "on Tuesday" and place
    /// "Sakura Sushi" give title "Dinner", amount 42.50, that Tuesday, and place "Sakura Sushi".
    init(
        spokenExpense: SpokenExpense,
        spokenText: String,
        now: Date,
        calendar: Calendar = .current
    ) {
        let amount: Decimal? = SpokenAmount.isRefundOrIncome(in: spokenText)
            ? nil
            : SpokenAmount.value(in: spokenExpense.amount ?? "")
        let trimmedDate: String = spokenExpense.date?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let datePhrase: String? = trimmedDate.isEmpty ? nil : trimmedDate
        let date: Date? = datePhrase.flatMap { phrase in
            SpokenDate.value(
                in: phrase,
                now: now,
                calendar: calendar
            )
        }
        self.init(
            draft: ExpenseDraft(
                title: Self.capitalizingFirstLetter(of: spokenExpense.what),
                amount: amount,
                place: spokenExpense.place?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "",
                date: date ?? now,
                source: .voice,
                spokenText: spokenText
            ),
            datePhrase: datePhrase,
            wasDateRead: datePhrase == nil || date != nil
        )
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
