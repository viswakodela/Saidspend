import Foundation
import SaidspendRepository
import SaidspendShared

/// One expense picked out of what was said, as the confirm card shows and edits it.
public struct HeardExpense: Identifiable, Equatable {
    public let id: UUID

    /// Picking a date on the card also fills in `date`.
    public var draft: ExpenseDraft {
        didSet {
            if draft.date != oldValue.date {
                date = draft.date
            }
        }
    }

    /// What the amount field shows, typed with the locale's decimal separator.
    /// Changing it updates the draft's amount.
    public var amountText: String {
        didSet {
            draft.amount = Decimal(string: amountText, locale: Locale.current)
        }
    }

    /// The date as it was said, such as "on Tuesday", for the "Date from …" line.
    /// Nil when no date was said and the expense is dated today.
    public let datePhrase: String?

    /// False when no amount was heard, so the card asks for one.
    public let wasAmountHeard: Bool

    /// The expense's date, or nil when one was said but couldn't be read, such as
    /// "November 31". The card then asks for a date, and Save waits for it.
    public private(set) var date: Date?

    /// False when a date was said but couldn't be read. It stays false after the user chooses
    /// one, so the card doesn't say the chosen date came from the words.
    public let wasDateRead: Bool

    /// True when the card can save it: every needed field is filled in, the date included.
    public var isComplete: Bool {
        draft.isComplete && !isDateMissing
    }

    /// True while What is empty, so the card shows an error for it.
    public var isTitleMissing: Bool {
        draft.missingFields.contains(.title)
    }

    /// True while the amount is empty or zero, so the card shows an error for it.
    public var isAmountMissing: Bool {
        draft.missingFields.contains(.amount)
    }

    /// True while a date that couldn't be read hasn't been chosen yet.
    public var isDateMissing: Bool {
        date == nil
    }

    public init(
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

    /// The confirm card's expense when the model failed: all the words go in What for the user
    /// to sort out. `now` is when the user started speaking, and is the expense's date.
    public init(
        unparsedText: String,
        now: Date
    ) {
        self.init(
            draft: ExpenseDraft(
                title: unparsedText,
                date: now,
                source: .voice,
                spokenText: unparsedText
            )
        )
    }

    /// Sets the date the user chose on the card, even when it's the day the draft already had.
    public mutating func choose(date: Date) {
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
    /// The category is the one the model chose from `categories`; when it gave a word that
    /// isn't one of the user's categories, it's Other and that word goes into Notes.
    /// An amount in another currency isn't converted: it's saved in `currencyCode`, and the
    /// words go into Notes ("Said as thirty euros").
    /// For example, what "dinner", amount "forty-two fifty", date "on Tuesday", place
    /// "Sakura Sushi" and category "Food & Dining" give title "Dinner", amount 42.50,
    /// that Tuesday, place "Sakura Sushi" and Food & Dining.
    init(
        spokenExpense: SpokenExpense,
        spokenText: String,
        now: Date,
        categories: [ExpenseCategory] = [],
        currencyCode: String = Locale.current.currency?.identifier ?? "USD",
        calendar: Calendar = .current
    ) {
        let trimmedDate: String = spokenExpense.date?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let datePhrase: String? = trimmedDate.isEmpty ? nil : trimmedDate
        let amountPhrase: String? = Self.saidAmountPhrase(
            spokenExpense.amount,
            spokenText: spokenText,
            datePhrase: datePhrase
        )
        let amount: Decimal? = SpokenAmount.isRefundOrIncome(in: spokenText)
            ? nil
            : amountPhrase.flatMap { phrase in
                SpokenAmount.value(in: phrase)
            }
        let date: Date? = datePhrase.flatMap { phrase in
            SpokenDate.value(
                in: phrase,
                now: now,
                calendar: calendar
            )
        }
        let saidWhat: String? = Self.saidWhat(
            spokenExpense.what,
            spokenText: spokenText,
            amountAndDatePhrases: [spokenExpense.amount, spokenExpense.date].compactMap { $0 }
        )
        let place: String = Self.realPlace(
            spokenExpense.place,
            what: saidWhat,
            datePhrase: datePhrase,
            spokenText: spokenText
        ) ?? ""
        let what: String = saidWhat ?? place
        let spokenCategory: String = Self.supportedCategory(
            spokenExpense.category,
            what: what,
            spokenText: spokenText
        )
        let category: ExpenseCategory? = Self.category(
            named: spokenCategory,
            in: categories
        )
        let foreignAmount: String? = amountPhrase.flatMap { phrase in
            SpokenCurrency.foreignAmount(
                in: phrase,
                spokenText: spokenText,
                currencyCode: currencyCode
            )
        }
        self.init(
            draft: ExpenseDraft(
                title: Self.capitalizingFirstLetter(of: what),
                amount: amount,
                currencyCode: currencyCode,
                place: place,
                date: date ?? now,
                notes: Self.notes(
                    unknownCategory: category == nil && !Self.isOther(spokenCategory, in: categories) ? spokenCategory : "",
                    foreignAmount: foreignAmount
                ),
                categoryID: (category ?? categories.first(where: \.isOther))?.id,
                source: .voice,
                spokenText: spokenText
            ),
            datePhrase: datePhrase,
            wasDateRead: datePhrase == nil || date != nil
        )
    }

    // MARK: - Helpers

    // What the other fields can't hold: "Pets. Said as thirty euros".
    private static func notes(
        unknownCategory: String,
        foreignAmount: String?
    ) -> String {
        guard let foreignAmount else {
            return unknownCategory
        }
        let saidAs: String = String(localized: .voiceConfirmSaidAs(foreignAmount))
        return unknownCategory.isEmpty ? saidAs : unknownCategory + ". " + saidAs
    }

    // "other" is the Other category itself, not a word to keep in Notes.
    private static func isOther(
        _ name: String,
        in categories: [ExpenseCategory]
    ) -> Bool {
        categories.contains { category in
            category.isOther && category.name.compare(name, options: .caseInsensitive) == .orderedSame
        }
    }

    // The user's category the model chose, matched by name ignoring case. Other and names
    // that aren't the user's give nil, so the spoken word goes into Notes.
    // "food & dining" → Food & Dining; "Pets" with no Pets category → nil.
    private static func category(
        named name: String?,
        in categories: [ExpenseCategory]
    ) -> ExpenseCategory? {
        let trimmed: String = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !trimmed.isEmpty else {
            return nil
        }
        return categories.first { category in
            !category.isOther && category.name.compare(trimmed, options: .caseInsensitive) == .orderedSame
        }
    }

    // True when the words, or the same amount said another way, are in the transcript.
    // "$300" is found in "around three hundred dollars" by reading each run of up to four
    // words as an amount: "three hundred dollars" gives 300.
    private static func wasSaid(
        amountPhrase: String,
        in spokenText: String
    ) -> Bool {
        if spokenText.range(of: amountPhrase, options: .caseInsensitive) != nil {
            return true
        }
        guard let value: Decimal = SpokenAmount.value(in: amountPhrase) else {
            return false
        }
        let saidWords: [String] = spokenText.split(separator: " ").map(String.init)
        for start in saidWords.indices {
            for length in 1...4 where start + length <= saidWords.count {
                let run: String = saidWords[start..<(start + length)].joined(separator: " ")
                if SpokenAmount.value(in: run) == value {
                    return true
                }
            }
        }
        return false
    }

    // The model's What, only when every word of it was said. The model sometimes fills What
    // when nothing was said, such as "Money", or with the amount or date, such as "200 dollars";
    // both give nil, and so does "spent". "dinner" from "Spent twenty on dinner" is kept.
    private static func saidWhat(
        _ what: String?,
        spokenText: String,
        amountAndDatePhrases: [String]
    ) -> String? {
        let phrase: String = what?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let saidWords: Set<String> = Set(words(in: spokenText))
        let amountAndDateWords: Set<String> = Set(amountAndDatePhrases.flatMap(words(in:)))
        let whatWords: [String] = words(in: phrase)
        guard !whatWords.isEmpty,
              whatWords.allSatisfy(saidWords.contains),
              !whatWords.allSatisfy(amountAndDateWords.union(spendingWords).contains) else {
            return nil
        }
        return phrase
    }

    // The model's place, unless it only fills the field: "N/A", the date again ("Saturday"),
    // or the What again ("brunch", or "internet" from "internet bill"). A place that repeats
    // the What is kept when it was said as one: "Chicago" in "Flight to Chicago".
    private static func realPlace(
        _ place: String?,
        what: String?,
        datePhrase: String?,
        spokenText: String
    ) -> String? {
        let phrase: String = place?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let placeWords: [String] = words(in: phrase)
        guard !placeWords.isEmpty, !emptyAnswers.contains(phrase.lowercased()) else {
            return nil
        }
        let dateWords: Set<String> = Set(words(in: datePhrase ?? ""))
        guard !placeWords.allSatisfy(dateWords.contains) else {
            return nil
        }
        let whatWords: Set<String> = Set(words(in: what ?? ""))
        let repeatsWhat: Bool = placeWords.allSatisfy(whatWords.contains)
        guard !repeatsWhat || wasSaidAsPlace(placeWords, in: spokenText) else {
            return nil
        }
        return phrase
    }

    // True when the words come right after "at", "to" and the like: "at Home Depot",
    // "to the airport".
    private static func wasSaidAsPlace(
        _ placeWords: [String],
        in spokenText: String
    ) -> Bool {
        let saidWords: [String] = words(in: spokenText)
        return saidWords.indices.contains { start in
            guard saidWords[start...].starts(with: placeWords) else {
                return false
            }
            let wordsBefore: [String] = saidWords[..<start].suffix(2).reversed()
            guard let wordBefore = wordsBefore.first else {
                return false
            }
            return placePrepositions.contains(wordBefore)
                || (wordBefore == "the" && wordsBefore.last.map(placePrepositions.contains) == true)
        }
    }

    // The model's category, or "" when there was no What or place to judge it from and it
    // wasn't said either: "Spent $75 yesterday" can't be Food & Dining.
    private static func supportedCategory(
        _ category: String?,
        what: String,
        spokenText: String
    ) -> String {
        let phrase: String = category?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let saidWords: Set<String> = Set(words(in: spokenText))
        guard !what.isEmpty || words(in: phrase).allSatisfy(saidWords.contains) else {
            return ""
        }
        return phrase
    }

    private static let spendingWords: Set<String> = ["i", "spent", "paid", "bought", "cost"]
    private static let emptyAnswers: Set<String> = ["n/a", "na", "none", "null", "empty", "unknown"]
    private static let placePrepositions: Set<String> = ["at", "from", "in", "to", "near"]

    // "Taxi to the airport!" → ["taxi", "to", "the", "airport"]
    private static func words(in text: String) -> [String] {
        text.lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { word in
                !word.isEmpty
            }
    }

    // The model's amount words, only when the user really said them and they aren't part of
    // the date. The model sometimes makes up an amount, such as "forty-two fifty" for
    // "November 30", or takes the day: "30" from "November 30" gives nil. It also rewrites
    // words, so "three hundred dollars" counts as said when the transcript has "$300".
    private static func saidAmountPhrase(
        _ amount: String?,
        spokenText: String,
        datePhrase: String?
    ) -> String? {
        let phrase: String = amount?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !phrase.isEmpty, wasSaid(amountPhrase: phrase, in: spokenText) else {
            return nil
        }
        if let datePhrase, datePhrase.range(of: phrase, options: .caseInsensitive) != nil {
            return nil
        }
        return phrase
    }

    // "dinner at home" → "Dinner at home"
    private static func capitalizingFirstLetter(of text: String) -> String {
        let trimmed: String = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let first = trimmed.first else {
            return trimmed
        }
        return first.uppercased() + trimmed.dropFirst()
    }
}
