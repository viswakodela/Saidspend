import Foundation

/// Turns the date phrase the model copied into a day, in English.
///
/// "yesterday", "on Tuesday", "last Friday", "3 days ago" and "December 30" all give the most
/// recent past day they can mean. A weekday that is today means a week ago, and a date with no
/// year means its latest past year (docs/VOICE.md). Nil when no day can be read, for days
/// still to come, and for named days such as "Black Friday", so the card asks for a date.
public enum SpokenDate {
    // MARK: - Reading

    /// "Today" is `now`, so the caller passes when the user started speaking.
    public static func value(
        in phrase: String,
        now: Date,
        calendar: Calendar
    ) -> Date? {
        let text: String = phrase.lowercased()
        // "Last Friday!" → ["last", "friday"], so each reader can look words up without
        // caring about case or punctuation.
        let words: [String] = digitDays(
            in: text.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init)
        )
        guard !words.contains("tomorrow"), !words.contains("next") else {
            return nil
        }
        guard !isNamedDay(words: words) else {
            return nil
        }
        let today: Date = calendar.startOfDay(for: now)
        // Each reader tries one way of saying "N days ago"; the first that matches wins.
        // Weekdays come before "morning", so "Tuesday morning" is Tuesday, not today.
        let daysAgo: Int? = daysAgoFromRelativeWords(text: text, words: words)
            ?? daysAgoFromCountAndUnit(words: words)
            ?? daysAgoFromWeekday(words: words, today: today, calendar: calendar)
            ?? daysAgoFromTimeOfDay(words: words)
        if let daysAgo {
            return day(daysAgo: daysAgo, now: now, today: today, calendar: calendar)
        }
        // With a month named, only that month counts: "November 31st" is nil, not October 31.
        guard !words.contains(where: { months[$0] != nil }) else {
            return monthAndDay(words: words, today: today, calendar: calendar)
        }
        return dayOfMonth(words: words, today: today, calendar: calendar)
    }

    // MARK: - Relative days

    // "yesterday", "last night", "the day before yesterday".
    private static func daysAgoFromRelativeWords(
        text: String,
        words: [String]
    ) -> Int? {
        if text.contains("day before yesterday") {
            return 2
        }
        if words.contains("yesterday") || text.contains("last night") {
            return 1
        }
        return nil
    }

    // "today", "this morning". After the weekday, so "Tuesday morning" is Tuesday.
    private static func daysAgoFromTimeOfDay(words: [String]) -> Int? {
        let todayWords: Set<String> = ["today", "tonight", "morning", "afternoon", "evening"]
        return todayWords.isDisjoint(with: words) ? nil : 0
    }

    // "3 days ago", "two weeks ago", "a week ago", "a couple of days ago".
    private static func daysAgoFromCountAndUnit(words: [String]) -> Int? {
        guard words.contains("ago") else {
            return nil
        }
        for (index, word) in words.enumerated() where index > 0 {
            let count: Int? = words[..<index].last { $0 != "of" }.flatMap(number(from:))
            switch word {
            case "day", "days":
                return count
            case "week", "weeks":
                return count.map { $0 * 7 }
            default:
                continue
            }
        }
        return nil
    }

    // "on Tuesday", "last Friday". Today's own weekday means a week ago.
    private static func daysAgoFromWeekday(
        words: [String],
        today: Date,
        calendar: Calendar
    ) -> Int? {
        guard let target: Int = words.lazy.compactMap({ weekdays[$0] }).first else {
            return nil
        }
        let todayWeekday: Int = calendar.component(.weekday, from: today)
        let daysAgo: Int = (todayWeekday - target + 7) % 7
        return daysAgo == 0 ? 7 : daysAgo
    }

    // MARK: - Calendar dates

    // "December 30", "30th of December", "Dec 30 2025".
    private static func monthAndDay(
        words: [String],
        today: Date,
        calendar: Calendar
    ) -> Date? {
        guard let monthIndex: Int = words.firstIndex(where: { months[$0] != nil }),
              let month: Int = months[words[monthIndex]] else {
            return nil
        }
        let year: Int? = words.lazy.compactMap { word in
            Int(word).flatMap { (1900...2100).contains($0) ? $0 : nil }
        }.first
        let neighbours: [String] = [
            monthIndex + 1 < words.count ? words[monthIndex + 1] : "",
            monthIndex >= 1 ? words[monthIndex - 1] : "",
            monthIndex >= 2 ? words[monthIndex - 2] : "",
        ]
        guard let day: Int = neighbours.lazy.compactMap({ dayNumber(from: $0) }).first else {
            return nil
        }
        if let year {
            return validDate(year: year, month: month, day: day, calendar: calendar)
        }
        let thisYear: Int = calendar.component(.year, from: today)
        for candidateYear in stride(from: thisYear, through: thisYear - 8, by: -1) {
            if let date: Date = validDate(year: candidateYear, month: month, day: day, calendar: calendar),
               date <= today {
                return date
            }
        }
        return nil
    }

    // "on the 5th": this month if it's already come, otherwise the latest month that had it.
    private static func dayOfMonth(
        words: [String],
        today: Date,
        calendar: Calendar
    ) -> Date? {
        guard let day: Int = words.lazy.compactMap({ ordinalDay(from: $0) }).first else {
            return nil
        }
        for monthsBack in 0...12 {
            guard let month: Date = calendar.date(byAdding: .month, value: -monthsBack, to: today) else {
                continue
            }
            let parts: DateComponents = calendar.dateComponents([.year, .month], from: month)
            guard let year: Int = parts.year,
                  let monthNumber: Int = parts.month,
                  let date: Date = validDate(year: year, month: monthNumber, day: day, calendar: calendar),
                  date <= today else {
                continue
            }
            return date
        }
        return nil
    }

    // Calendar rolls Feb 30 over to March 2; this says nil instead.
    private static func validDate(
        year: Int,
        month: Int,
        day: Int,
        calendar: Calendar
    ) -> Date? {
        let parts: DateComponents = DateComponents(year: year, month: month, day: day)
        guard let date: Date = calendar.date(from: parts) else {
            return nil
        }
        let check: DateComponents = calendar.dateComponents([.year, .month, .day], from: date)
        guard check.year == year, check.month == month, check.day == day else {
            return nil
        }
        return date
    }

    // MARK: - Helpers

    // "Black Friday" is one day a year, not the latest Friday.
    private static func isNamedDay(words: [String]) -> Bool {
        zip(words, words.dropFirst()).contains { first, second in
            namedDays.contains([first, second])
        }
    }

    // Days said as words become digits, so the readers only handle one form. The model
    // sometimes writes the day out even when the transcript has digits.
    // ["november", "thirty"] → ["november", "30"], ["the", "twenty", "first"] → ["the", "21st"].
    private static func digitDays(in words: [String]) -> [String] {
        var result: [String] = []
        var index: Int = 0
        while index < words.count {
            let word: String = words[index]
            let next: String = index + 1 < words.count ? words[index + 1] : ""
            if let tens: Int = dayTens[word], let unit: (Int, Bool) = dayUnits[next], unit.0 < 10 {
                result.append("\(tens + unit.0)" + (unit.1 ? "th" : ""))
                index += 2
            } else if let tens: Int = dayTens[word] {
                result.append("\(tens)")
                index += 1
            } else if let tensOrdinal: Int = dayTensOrdinals[word] {
                result.append("\(tensOrdinal)th")
                index += 1
            } else if let unit: (Int, Bool) = dayUnits[word], unit.1 {
                result.append("\(unit.0)th")
                index += 1
            } else {
                result.append(word)
                index += 1
            }
        }
        return result
    }

    // Today keeps the moment the user spoke; any other day starts at midnight.
    private static func day(
        daysAgo: Int,
        now: Date,
        today: Date,
        calendar: Calendar
    ) -> Date? {
        guard daysAgo > 0 else {
            return now
        }
        return calendar.date(byAdding: .day, value: -daysAgo, to: today)
    }

    // "3" and "three" both give 3.
    private static func number(from word: String) -> Int? {
        if let digits: Int = Int(word) {
            return digits
        }
        return spokenNumbers[word]
    }

    // "30" and "30th" give 30; only 1 to 31.
    private static func dayNumber(from word: String) -> Int? {
        let digits: String = String(word.prefix(while: { $0.isNumber }))
        let ending: String = String(word.dropFirst(digits.count))
        guard let day: Int = Int(digits),
              (1...31).contains(day),
              ending.isEmpty || ordinalEndings.contains(ending) else {
            return nil
        }
        return day
    }

    // "5th" gives 5; a bare "5" doesn't, as it could be an amount.
    private static func ordinalDay(from word: String) -> Int? {
        let digits: String = String(word.prefix(while: { $0.isNumber }))
        guard ordinalEndings.contains(String(word.dropFirst(digits.count))) else {
            return nil
        }
        return dayNumber(from: word)
    }

    private static let ordinalEndings: Set<String> = ["st", "nd", "rd", "th"]

    private static let dayTens: [String: Int] = ["twenty": 20, "thirty": 30]

    private static let dayTensOrdinals: [String: Int] = ["twentieth": 20, "thirtieth": 30]

    // A day word and whether it's an ordinal ("first"). Cardinals stay words here so
    // `number(from:)` still reads "three days ago"; they only become digits after
    // "twenty" or "thirty".
    private static let dayUnits: [String: (Int, Bool)] = [
        "one": (1, false), "two": (2, false), "three": (3, false), "four": (4, false),
        "five": (5, false), "six": (6, false), "seven": (7, false), "eight": (8, false),
        "nine": (9, false),
        "first": (1, true), "second": (2, true), "third": (3, true), "fourth": (4, true),
        "fifth": (5, true), "sixth": (6, true), "seventh": (7, true), "eighth": (8, true),
        "ninth": (9, true), "tenth": (10, true), "eleventh": (11, true), "twelfth": (12, true),
        "thirteenth": (13, true), "fourteenth": (14, true), "fifteenth": (15, true),
        "sixteenth": (16, true), "seventeenth": (17, true), "eighteenth": (18, true),
        "nineteenth": (19, true),
    ]

    private static let spokenNumbers: [String: Int] = [
        "a": 1, "an": 1, "one": 1, "two": 2, "three": 3, "four": 4, "five": 5,
        "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10, "couple": 2,
    ]

    private static let namedDays: [[String]] = [
        ["black", "friday"], ["good", "friday"], ["cyber", "monday"], ["easter", "monday"], ["easter", "sunday"],
    ]

    // Calendar's numbering: Sunday is 1.
    private static let weekdays: [String: Int] = [
        "sunday": 1, "monday": 2, "tuesday": 3, "wednesday": 4,
        "thursday": 5, "friday": 6, "saturday": 7,
    ]

    private static let months: [String: Int] = [
        "january": 1, "jan": 1, "february": 2, "feb": 2, "march": 3, "mar": 3,
        "april": 4, "apr": 4, "may": 5, "june": 6, "jun": 6, "july": 7, "jul": 7,
        "august": 8, "aug": 8, "september": 9, "sep": 9, "sept": 9, "october": 10, "oct": 10,
        "november": 11, "nov": 11, "december": 12, "dec": 12,
    ]
}
