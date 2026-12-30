import CoreVoice
import Foundation
import SaidspendRepository
@testable import Saidspend

/// Stands in for the on-device model: it answers only when the test calls `answer(with:)`,
/// so a test that never does has a model that takes forever.
@MainActor
final class FakeExpenseParser: ExpenseParsing {
    private let answers: AsyncStream<[HeardExpense]>
    private let continuation: AsyncStream<[HeardExpense]>.Continuation

    init() {
        (answers, continuation) = AsyncStream.makeStream(of: [HeardExpense].self)
    }

    func heardExpenses(
        in spokenText: String,
        startedListeningAt: Date,
        categories: [ExpenseCategory]
    ) async throws -> [HeardExpense] {
        for await answer in answers {
            return answer
        }
        throw CancellationError()
    }

    func answer(with expenses: [HeardExpense]) {
        continuation.yield(expenses)
    }
}
