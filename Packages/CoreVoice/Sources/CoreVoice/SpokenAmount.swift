import Foundation

/// Turns the amount phrase the model copied into a number, in English.
///
/// "forty-two fifty" gives 42.50, "twenty bucks" gives 20, "$12" gives 12, "1.5k" gives 1500.
/// Nil when no amount can be read. Spoken prices read as dollars and cents, so a second
/// number under 100 after the first is the cents ("twelve fifty" is 12.50, not 62).
public enum SpokenAmount {
    // MARK: - Reading

    public static func value(in phrase: String) -> Decimal? {
        let text: String = phrase.lowercased()
        let value: Decimal? = digitsValue(in: text) ?? wordsValue(in: text)
        guard let value, value > 0 else {
            return nil
        }
        return value
    }

    /// Refunds and income aren't expenses, so the card asks for the amount instead
    /// (docs/VOICE.md). For example, "got a refund of twelve dollars" is one. Paying income tax
    /// isn't: that's an expense.
    public static func isRefundOrIncome(in spokenText: String) -> Bool {
        let text: String = spokenText.lowercased()
            .replacingOccurrences(of: "income tax", with: "tax")
        return refundWords.contains { word in
            text.contains(word)
        }
    }

    // MARK: - Digits

    // "$42.50", "1,200", "1.5k" and "42 dollars 50 cents".
    private static func digitsValue(in text: String) -> Decimal? {
        let matches: [Regex<Substring>.Match] = text.matches(of: /\d[\d,]*(?:\.\d+)?/)
        guard let first: Regex<Substring>.Match = matches.first else {
            return nil
        }
        guard var value: Decimal = decimal(from: first.output) else {
            return nil
        }
        let wordAfterFirst: String = wordAfter(first.range.upperBound, in: text)
        if thousandWords.contains(wordAfterFirst) {
            return value * 1000
        }
        if centWords.contains(wordAfterFirst) {
            return value / 100
        }
        if matches.count > 1,
           let second: Decimal = decimal(from: matches[1].output),
           centWords.contains(wordAfter(matches[1].range.upperBound, in: text)) {
            value += second / 100
        }
        return value
    }

    private static func decimal(from digits: Substring) -> Decimal? {
        Decimal(
            string: digits.replacingOccurrences(of: ",", with: ""),
            locale: Locale(identifier: "en_US_POSIX")
        )
    }

    // The letters that come right after a number: "1.5k" gives "k", "50 cents" gives "cents".
    private static func wordAfter(_ index: String.Index, in text: String) -> String {
        String(text[index...].drop(while: { $0 == " " }).prefix(while: { $0.isLetter }))
    }

    // MARK: - Words

    private static func wordsValue(in text: String) -> Decimal? {
        var reader: WordNumberReader = WordNumberReader()
        for word in text.split(whereSeparator: { !$0.isLetter }) {
            reader.read(String(word))
        }
        return reader.value
    }

    private static let thousandWords: Set<String> = ["k", "thousand", "grand"]
    private static let centWords: Set<String> = ["cent", "cents"]
    private static let refundWords: [String] = [
        "refund", "reimburse", "salary", "paycheck", "income", "got paid", "cashback", "cash back",
    ]
}

/// Reads number words one at a time: "forty", "two", "fifty" gives the numbers 42 and 50.
private struct WordNumberReader {
    private static let small: [String: Int] = [
        "zero": 0, "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7,
        "eight": 8, "nine": 9, "ten": 10, "eleven": 11, "twelve": 12, "thirteen": 13,
        "fourteen": 14, "fifteen": 15, "sixteen": 16, "seventeen": 17, "eighteen": 18,
        "nineteen": 19, "twenty": 20, "thirty": 30, "forty": 40, "fifty": 50, "sixty": 60,
        "seventy": 70, "eighty": 80, "ninety": 90,
    ]

    private var numbers: [Int] = []
    private var indexBeforeCents: Int?
    private var total: Int = 0
    private var current: Int = 0
    private var isReading: Bool = false

    /// Dollars, plus the cents when a second number follows.
    var value: Decimal? {
        var copy: WordNumberReader = self
        copy.finishNumber()
        guard let dollars: Int = copy.numbers.first else {
            return nil
        }
        guard copy.numbers.count > 1 else {
            return copy.indexBeforeCents == 0 ? Decimal(dollars) / 100 : Decimal(dollars)
        }
        let cents: Int = copy.numbers[1]
        guard (1...99).contains(cents) else {
            return Decimal(dollars)
        }
        return Decimal(dollars) + Decimal(cents) / 100
    }

    mutating func read(_ word: String) {
        if let number: Int = Self.small[word] {
            add(number)
            return
        }
        switch word {
        case "hundred":
            current = max(current, 1) * 100
            isReading = true
        case "thousand", "grand", "k":
            total += max(current, 1) * 1000
            current = 0
            isReading = true
        case "dollar", "dollars", "buck", "bucks":
            finishNumber()
        case "cent", "cents":
            finishNumber()
            indexBeforeCents = numbers.count - 1
        default:
            break
        }
    }

    // "forty" then "two" is one number (42); "forty-two" then "fifty" is two (42 and 50).
    private mutating func add(_ number: Int) {
        let lastTwoDigits: Int = current % 100
        let continuesNumber: Bool = lastTwoDigits == 0
            || (lastTwoDigits >= 20 && lastTwoDigits % 10 == 0 && number < 10)
        if !continuesNumber {
            finishNumber()
        }
        current += number
        isReading = true
    }

    private mutating func finishNumber() {
        guard isReading else {
            return
        }
        numbers.append(total + current)
        total = 0
        current = 0
        isReading = false
    }
}
