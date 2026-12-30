import Foundation

/// Finds a currency other than the user's in an amount that was said, in English.
///
/// Amounts are saved in the user's currency without converting them, so the words go into
/// Notes instead. For example, for a user with Canadian dollars, "thirty euros" and "20 US
/// dollars" are foreign, and "thirty dollars" isn't.
public enum SpokenCurrency {
    // MARK: - Reading

    /// The amount with its currency, such as "thirty euros", or nil when it's the user's
    /// currency or none was said.
    ///
    /// The model sometimes leaves the currency out of the amount, so the words next to it in
    /// `spokenText` count too: "thirty" in "Thirty euros for lunch" gives "thirty euros".
    public static func foreignAmount(
        in amountPhrase: String,
        spokenText: String,
        currencyCode: String
    ) -> String? {
        let phrase: String = withCurrency(amountPhrase, in: spokenText)
        guard let codes = currencyCodes(in: phrase), !codes.contains(currencyCode) else {
            return nil
        }
        return phrase
    }

    // MARK: - Helpers

    // Adds a symbol right before the amount, or the one or two words right after it, when
    // they name a currency.
    private static func withCurrency(
        _ amountPhrase: String,
        in spokenText: String
    ) -> String {
        guard currencyCodes(in: amountPhrase) == nil,
              let range = spokenText.range(of: amountPhrase, options: .caseInsensitive) else {
            return amountPhrase
        }
        if let symbol = spokenText[..<range.lowerBound].last, symbolCodes[symbol] != nil {
            return String(symbol) + amountPhrase
        }
        let wordsAfter: [String] = spokenText[range.upperBound...]
            .split(separator: " ")
            .prefix(2)
            .map { $0.trimmingCharacters(in: .punctuationCharacters) }
        guard let firstWord = wordsAfter.first else {
            return amountPhrase
        }
        // "20 US dollars" needs both words.
        let isDollarCountry: Bool = dollarCountryCodes[firstWord.lowercased()] != nil
        let currencyWords: String = wordsAfter.prefix(isDollarCountry ? 2 : 1).joined(separator: " ")
        guard currencyCodes(in: currencyWords) != nil else {
            return amountPhrase
        }
        return amountPhrase + " " + currencyWords
    }

    // Every currency the words could mean, since many countries share a name: "pesos" gives
    // Mexico's, Chile's and more. Nil when no currency was said.
    private static func currencyCodes(in phrase: String) -> Set<String>? {
        let words: [String] = phrase.lowercased()
            .split(whereSeparator: { !$0.isLetter })
            .map(String.init)
        let isInDollars: Bool = phrase.contains("$") || words.contains(where: dollarWords.contains)
        if isInDollars, let code = words.compactMap({ dollarCountryCodes[$0] }).first {
            return [code]
        }
        if let codes = words.compactMap({ wordCodes[$0] }).first {
            return codes
        }
        if let codes = phrase.compactMap({ symbolCodes[$0] }).first {
            return codes
        }
        return isInDollars ? dollarCodes : nil
    }

    private static let dollarWords: Set<String> = ["dollar", "dollars", "buck", "bucks"]

    private static let dollarCountryCodes: [String: String] = [
        "us": "USD",
        "american": "USD",
        "canadian": "CAD",
        "australian": "AUD",
    ]

    private static let dollarCodes: Set<String> = [
        "USD", "CAD", "AUD", "NZD", "SGD", "HKD", "TWD", "BBD", "BMD", "BND", "BSD", "BZD",
        "FJD", "GYD", "JMD", "KYD", "LRD", "NAD", "SBD", "SRD", "TTD", "XCD",
    ]

    private static let symbolCodes: [Character: Set<String>] = [
        "$": dollarCodes,
        "€": ["EUR"],
        "£": poundCodes,
        "¥": ["JPY", "CNY"],
        "₹": ["INR"],
        "₩": ["KRW"],
    ]

    private static let poundCodes: Set<String> = ["GBP", "EGP", "FKP", "GIP", "LBP", "SDG", "SHP", "SSP", "SYP"]
    private static let rupeeCodes: Set<String> = ["INR", "PKR", "LKR", "NPR", "MUR", "SCR"]
    private static let pesoCodes: Set<String> = ["MXN", "ARS", "CLP", "COP", "CUP", "DOP", "PHP", "UYU"]
    private static let francCodes: Set<String> = [
        "CHF", "BIF", "CDF", "DJF", "GNF", "KMF", "RWF", "XAF", "XOF", "XPF",
    ]

    private static let wordCodes: [String: Set<String>] = [
        "euro": ["EUR"],
        "euros": ["EUR"],
        "pound": poundCodes,
        "pounds": poundCodes,
        "quid": ["GBP"],
        "yen": ["JPY"],
        "yuan": ["CNY"],
        "won": ["KRW", "KPW"],
        "rupee": rupeeCodes,
        "rupees": rupeeCodes,
        "peso": pesoCodes,
        "pesos": pesoCodes,
        "franc": francCodes,
        "francs": francCodes,
        "baht": ["THB"],
    ]
}
