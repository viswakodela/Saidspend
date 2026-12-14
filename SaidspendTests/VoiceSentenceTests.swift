import Foundation
import FoundationModels
import SaidspendRepository
import Testing
@testable import Saidspend

/// Says real sentences to the real on-device model and checks what the confirm card would
/// show. It catches the model making things up, such as "$42.50" or "Money" when nobody
/// said them, which the other tests can't, as they use made-up model answers.
///
/// Not part of ⌘U: the model doesn't always answer the same way, so the `realModel` tag is
/// excluded in the Saidspend test plan. It only runs with Apple Intelligence on. Run it from
/// the Test navigator after changing the model's instructions or guides (docs/TESTING.md). Each sentence is a separate test, so a
/// failure names the sentence.
@Suite(
    "Voice sentences",
    .serialized,
    .tags(.voice, .realModel),
    .enabled(if: isModelAvailable(), "Needs Apple Intelligence on this device or simulator")
)
struct VoiceSentenceTests {
    @available(iOS 26, *)
    @Test(arguments: voiceSentences)
    func confirmCard_showsWhatWasSaid(sentence: VoiceSentence) async throws {
        // Given
        let sut: ExpenseParser = ExpenseParser()
        let categories: [ExpenseCategory] = try await Repositories.inMemory().categories.categories()

        // When
        let spokenExpenses: [SpokenExpense] = try await sut.parse(
            sentence.text,
            categoryNames: categories.map(\.name)
        )

        // Then
        let spokenExpense: SpokenExpense = try #require(spokenExpenses.first)
        let heardExpense: HeardExpense = HeardExpense(
            spokenExpense: spokenExpense,
            spokenText: sentence.text,
            now: Self.now,
            categories: categories
        )
        #expect(heardExpense.draft.amount == sentence.amount)
        #expect(sentence.whats.contains(heardExpense.draft.title.lowercased()))
        #expect(heardExpense.draft.place.lowercased() == sentence.place.lowercased())
        #expect(heardExpense.date.map(Self.day) == sentence.day)
        let category: ExpenseCategory? = categories.first { category in
            category.id == heardExpense.draft.categoryID
        }
        #expect(
            category.map { sentence.categories.contains($0.name) } == true,
            "The model chose \(String(describing: spokenExpense.category))"
        )
    }

    // MARK: - Helpers

    private static let now: Date = Calendar.current.date(
        from: DateComponents(year: 2026, month: 12, day: 13, hour: 15, minute: 30)
    ) ?? .now

    private static func day(_ date: Date) -> Day {
        let parts: DateComponents = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return Day(
            year: parts.year ?? 0,
            month: parts.month ?? 0,
            day: parts.day ?? 0
        )
    }
}

// MARK: - Sentences

nonisolated func isModelAvailable() -> Bool {
    guard #available(iOS 26, *) else {
        return false
    }
    return SystemLanguageModel.default.isAvailable
}

nonisolated struct VoiceSentence: CustomTestStringConvertible, Sendable {
    let text: String
    let amount: Decimal?
    /// What the card's What may say, lowercased, such as ["dinner"]. More than one when
    /// either is fair: "groceries at Trader Joe's" can come back as either.
    let whats: Set<String>
    let place: String
    /// The names of the categories that fit, such as ["Food & Dining"]. More than one when
    /// either is fair: a furnace from Home Depot is Shopping or Bills & Utilities.
    let categories: Set<String>
    /// (year, month, day), or nil when the date can't be read.
    let day: Day?

    var testDescription: String {
        text
    }
}

nonisolated struct Day: Equatable, Sendable {
    let year: Int
    let month: Int
    let day: Int
}

// Said on Sunday 13 December 2026, so "Tuesday" is 8 December.
nonisolated let voiceSentences: [VoiceSentence] = [
    VoiceSentence(
        text: "Spent forty-two fifty on dinner at Sakura Sushi on Tuesday",
        amount: 42.5,
        whats: ["dinner"],
        place: "Sakura Sushi",
        categories: ["Food & Dining"],
        day: Day(year: 2026, month: 12, day: 8)
    ),
    VoiceSentence(
        text: "Dinner at Sakura Sushi on Tuesday",
        amount: nil,
        whats: ["dinner"],
        place: "Sakura Sushi",
        categories: ["Food & Dining"],
        day: Day(year: 2026, month: 12, day: 8)
    ),
    VoiceSentence(
        text: "200 dollars on November 30 at Home Depot",
        amount: 200,
        whats: ["home depot"],
        place: "Home Depot",
        categories: ["Shopping"],
        day: Day(year: 2026, month: 11, day: 30)
    ),
    VoiceSentence(
        text: "November 30 at airport for the taxi around $300.",
        amount: 300,
        whats: ["taxi"],
        place: "airport",
        categories: ["Transport"],
        day: Day(year: 2026, month: 11, day: 30)
    ),
    VoiceSentence(
        text: "Hundred dollars on November 31 for furnace at Home Depot",
        amount: 100,
        whats: ["furnace"],
        place: "Home Depot",
        categories: ["Shopping", "Bills & Utilities"],
        day: nil
    ),
    VoiceSentence(
        text: "Coffee yesterday",
        amount: nil,
        whats: ["coffee"],
        place: "",
        categories: ["Food & Dining"],
        day: Day(year: 2026, month: 12, day: 12)
    ),
    VoiceSentence(
        text: "Twenty bucks for lunch",
        amount: 20,
        whats: ["lunch"],
        place: "",
        categories: ["Food & Dining"],
        day: Day(year: 2026, month: 12, day: 13)
    ),
    VoiceSentence(
        text: "45 dollars on groceries at Trader Joe's yesterday",
        amount: 45,
        whats: ["groceries", "trader joe's"],
        place: "Trader Joe's",
        categories: ["Groceries"],
        day: Day(year: 2026, month: 12, day: 12)
    ),
]
