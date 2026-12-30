import SaidspendPreviews
import SaidspendTestSupport
@testable import CoreVoice
import Foundation
import FoundationModels
import SaidspendModels
import SaidspendRepository
import Testing
@testable import Saidspend

/// Says real sentences to the real on-device model and checks what the confirm card would
/// show. It catches the model making things up, such as "$42.50" or "Money" when nobody
/// said them, which the other tests can't, as they use made-up model answers.
///
/// Not part of ⌘U: the model doesn't always answer the same way, so the `realModel` tag is
/// excluded in the Saidspend test plan. It only runs with Apple Intelligence on. Run it from
/// the Test navigator after changing the model's instructions or guides (docs/TESTING.md).
/// Each sentence is a separate test, so a failure names the sentence. The sentences are in
/// VoiceSentences.swift.
@Suite(
    "Voice sentences",
    .serialized,
    .tags(.voice, .realModel),
    .enabled(if: isModelAvailable(), "Needs Apple Intelligence on this device or simulator")
)
struct VoiceSentenceTests {
    @available(iOS 26, *)
    @Test(arguments: tuningSentences)
    func confirmCard_showsWhatWasSaid(sentence: VoiceSentence) async throws {
        // Given
        let sut: ExpenseParser = makeSUT()
        let categories: [ExpenseCategory] = try await Repositories.inMemory().categories.categories()

        // When
        let spokenExpenses: [SpokenExpense] = try await sut.parse(
            sentence.text,
            categoryNames: categories.map(\.name)
        )

        // Then
        expectCard(
            for: spokenExpenses,
            toShow: sentence,
            categories: categories
        )
    }

    @available(iOS 26, *)
    @Test(arguments: heldBackSentences)
    func confirmCard_showsWhatWasSaid_whenHeldBack(sentence: VoiceSentence) async throws {
        // Given
        let sut: ExpenseParser = makeSUT()
        let categories: [ExpenseCategory] = try await Repositories.inMemory().categories.categories()

        // When
        let spokenExpenses: [SpokenExpense] = try await sut.parse(
            sentence.text,
            categoryNames: categories.map(\.name)
        )

        // Then
        expectCard(
            for: spokenExpenses,
            toShow: sentence,
            categories: categories
        )
    }

    // MARK: - Helpers

    private static let now: Date = Calendar.current.date(
        from: DateComponents(year: 2026, month: 12, day: 13, hour: 15, minute: 30)
    ) ?? .now

    @available(iOS 26, *)
    private func makeSUT() -> ExpenseParser {
        ExpenseParser()
    }

    @available(iOS 26, *)
    private func expectCard(
        for spokenExpenses: [SpokenExpense],
        toShow sentence: VoiceSentence,
        categories: [ExpenseCategory]
    ) {
        #expect(spokenExpenses.count == sentence.expenses.count)
        for (spokenExpense, expected) in zip(spokenExpenses, sentence.expenses) {
            let heardExpense: HeardExpense = HeardExpense(
                spokenExpense: spokenExpense,
                spokenText: sentence.text,
                now: Self.now,
                categories: categories
            )
            let what: String = Self.withoutArticle(heardExpense.draft.title.lowercased())
            let places: [String] = expected.places.map { place in
                place.lowercased()
            }
            let category: ExpenseCategory? = categories.first { category in
                category.id == heardExpense.draft.categoryID
            }
            #expect(heardExpense.draft.amount == expected.amount)
            #expect(expected.whats.contains(what))
            #expect(places.contains(heardExpense.draft.place.lowercased()))
            #expect(heardExpense.date.map(Self.day) == expected.day)
            #expect(
                category.map { expected.categories.contains($0.name) } == true,
                "The model chose \(String(describing: spokenExpense.category))"
            )
        }
    }

    // "a coffee" → "coffee": the model may copy the article, and either is fine on the card.
    private static func withoutArticle(_ what: String) -> String {
        for article in ["a ", "an ", "the "] where what.hasPrefix(article) {
            return String(what.dropFirst(article.count))
        }
        return what
    }

    private static func day(_ date: Date) -> Day {
        let parts: DateComponents = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return Day(
            parts.year ?? 0,
            parts.month ?? 0,
            parts.day ?? 0
        )
    }
}

nonisolated func isModelAvailable() -> Bool {
    guard #available(iOS 26, *) else {
        return false
    }
    return SystemLanguageModel.default.isAvailable
}
