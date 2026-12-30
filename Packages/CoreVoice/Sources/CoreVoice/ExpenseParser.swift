import Foundation
import FoundationModels
import SaidspendRepository

/// Asks Apple's on-device model to pick the expenses out of what the user said.
///
/// Each call starts a fresh `LanguageModelSession`, so one sentence never carries over into
/// the next. `@Generable` on `SpokenExpense` makes the model answer with a list of filled-in
/// fields rather than free text.
///
/// The class itself exists on every iOS version, so the view model can hold one. Before
/// iOS 26 it only throws.
public final class ExpenseParser: ExpenseParsing {
    private static let instructions: String = """
        You pick out expenses from what someone said while logging their spending.
        Return one entry for each expense they mention, or none if they mention no expense.
        Copy amounts, dates and places exactly as they were said: don't turn words into \
        numbers or work out dates.
        Leave a field empty when it wasn't said. Never make up details.
        The only exception is the category: pick it from the categories listed with the \
        sentence.
        """

    public init() {}

    public func heardExpenses(
        in spokenText: String,
        startedListeningAt: Date,
        categories: [ExpenseCategory]
    ) async throws -> [HeardExpense] {
        guard #available(iOS 26, *) else {
            throw ListeningError.notReady
        }
        let spokenExpenses: [SpokenExpense] = try await parse(
            spokenText,
            categoryNames: categories.map(\.name)
        )
        return spokenExpenses.map { spokenExpense in
            HeardExpense(
                spokenExpense: spokenExpense,
                spokenText: spokenText,
                now: startedListeningAt,
                categories: categories
            )
        }
    }

    /// For example: "Spent forty-two fifty on dinner at Sakura Sushi on Tuesday" gives one
    /// expense with what "dinner", amount "forty-two fifty", date "on Tuesday", place
    /// "Sakura Sushi" and, from `categoryNames`, category "Food & Dining". An empty
    /// list means nothing usable was heard.
    ///
    /// Throws when the model can't answer, such as a guardrail, an unsupported language, or
    /// text too long for it.
    @available(iOS 26, *)
    func parse(
        _ text: String,
        categoryNames: [String]
    ) async throws -> [SpokenExpense] {
        let session: LanguageModelSession = LanguageModelSession(instructions: Self.instructions)
        let prompt: String = """
            Categories: \(categoryNames.joined(separator: ", "))
            Sentence: \(text)
            """
        logVoice("understanding: \(prompt)")
        let response: LanguageModelSession.Response<[SpokenExpense]> = try await session.respond(
            to: prompt,
            generating: [SpokenExpense].self
        )
        logVoice("understood: \(response.content)")
        return response.content
    }
}
