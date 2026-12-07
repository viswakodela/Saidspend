import Foundation
import SaidspendRepository
import Testing
@testable import Saidspend

@MainActor
@Suite("Voice view model", .tags(.voice))
// Listening runs until it's cancelled. Tests that act while it runs start it in a Task
// and wait for `FakeSpeechTranscriber.waitUntilStarted()`, never on time.
struct VoiceViewModelTests {
    // MARK: - Steps

    @Test
    func init_startsOnListening() async throws {
        // When
        let sut: VoiceViewModel = try await makeSUT()

        // Then
        #expect(sut.step == .listening)
    }

    // MARK: - Listening

    @Test
    func onStepAppear_showsWhatIsHeardAndTheMicLevels() async throws {
        // Given
        let heard: Transcript = Transcript(settledText: "Lunch", inProgressText: "twelve")
        let transcriber: FakeSpeechTranscriber = FakeSpeechTranscriber(
            updates: [.audioLevel(0.2), .audioLevel(0.8), .transcript(heard)],
            endsAfterUpdates: true
        )
        let sut: VoiceViewModel = try await makeSUT(transcriber: transcriber)

        // When
        await sut.onStepAppear()

        // Then
        #expect(sut.transcript == heard)
        #expect(sut.audioLevels == [0.2, 0.8])
    }

    @Test
    func onStepAppear_keepsOnlyTheLatestFortyMicLevels() async throws {
        // Given
        let levels: [Double] = (1...50).map { Double($0) / 50 }
        let transcriber: FakeSpeechTranscriber = FakeSpeechTranscriber(
            updates: levels.map(TranscriberUpdate.audioLevel),
            endsAfterUpdates: true
        )
        let sut: VoiceViewModel = try await makeSUT(transcriber: transcriber)

        // When
        await sut.onStepAppear()

        // Then
        #expect(sut.audioLevels == Array(levels.suffix(40)))
    }

    @Test
    func onStepAppear_movesToUnderstanding_whenTheSessionEndsByItselfAfterWords() async throws {
        // Given
        let transcriber: FakeSpeechTranscriber = FakeSpeechTranscriber(
            updates: [.transcript(Transcript(settledText: "Lunch twelve dollars", inProgressText: ""))],
            endsAfterUpdates: true
        )
        let sut: VoiceViewModel = try await makeSUT(transcriber: transcriber)

        // When
        await sut.onStepAppear()

        // Then
        #expect(sut.step == .understanding)
    }

    @Test
    func onStepAppear_movesToNotUnderstood_whenTheSessionEndsWithNoWords() async throws {
        // Given
        let transcriber: FakeSpeechTranscriber = FakeSpeechTranscriber(endsAfterUpdates: true)
        let sut: VoiceViewModel = try await makeSUT(transcriber: transcriber)

        // When
        await sut.onStepAppear()

        // Then
        #expect(sut.step == .notUnderstood)
    }

    @Test
    func onStepAppear_showsTheError_whenTheMicCantStart() async throws {
        // Given
        let transcriber: FakeSpeechTranscriber = FakeSpeechTranscriber(startError: .microphoneOff)
        let sut: VoiceViewModel = try await makeSUT(transcriber: transcriber)

        // When
        await sut.onStepAppear()

        // Then
        #expect(sut.step == .error(.microphoneOff))
    }

    @Test(.timeLimit(.minutes(1)))
    func onStepAppear_turnsTheMicOff_whenCancelled() async throws {
        // Given
        let transcriber: FakeSpeechTranscriber = FakeSpeechTranscriber()
        let sut: VoiceViewModel = try await makeSUT(transcriber: transcriber)
        let listening: Task<Void, Never> = Task {
            await sut.onStepAppear()
        }
        await transcriber.waitUntilStarted()

        // When
        listening.cancel()
        await listening.value

        // Then
        #expect(transcriber.stopCallCount == 1)
    }

    @Test(.timeLimit(.minutes(1)))
    func onStepAppear_ignoresASecondStart_whileListening() async throws {
        // Given
        let transcriber: FakeSpeechTranscriber = FakeSpeechTranscriber()
        let sut: VoiceViewModel = try await makeSUT(transcriber: transcriber)
        let listening: Task<Void, Never> = Task {
            await sut.onStepAppear()
        }
        await transcriber.waitUntilStarted()

        // When
        await sut.onStepAppear()

        // Then
        #expect(transcriber.startCallCount == 1)
        listening.cancel()
        await listening.value
    }

    // MARK: - Stop

    @Test
    func onUserDidTapStop_movesToUnderstanding_whenSomethingWasHeard() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT(
            transcript: Transcript(
                settledText: "Lunch twelve dollars",
                inProgressText: ""
            )
        )

        // When
        sut.onUserDidTapStop()

        // Then
        #expect(sut.step == .understanding)
    }

    @Test
    func onUserDidTapStop_movesToNotUnderstood_whenNothingWasHeard() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT()

        // When
        sut.onUserDidTapStop()

        // Then
        #expect(sut.step == .notUnderstood)
    }

    // MARK: - Understanding

    @Test
    func onStepAppear_movesToConfirmWithWhatWasHeard_whenUnderstanding() async throws {
        // Given
        let said: String = "Spent forty-two fifty on dinner at Sakura Sushi"
        let parser: FakeExpenseParser = FakeExpenseParser(spokenExpenses: [
            SpokenExpense(what: "Dinner", amount: "forty-two fifty", place: "Sakura Sushi"),
        ])
        let sut: VoiceViewModel = try await makeSUT(
            parser: parser,
            step: .understanding,
            transcript: Transcript(settledText: said, inProgressText: "")
        )

        // When
        await sut.onStepAppear()

        // Then
        #expect(parser.parsedTexts == [said])
        #expect(sut.step == .confirm)
        let draft: ExpenseDraft? = sut.heardExpenses.first?.draft
        #expect(draft?.title == "Dinner")
        #expect(draft?.place == "Sakura Sushi")
        #expect(draft?.amount == nil)
        #expect(draft?.source == .voice)
    }

    @Test
    func onStepAppear_movesToNotUnderstood_whenTheParserFindsNothing() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT(
            parser: FakeExpenseParser(),
            step: .understanding,
            transcript: Transcript(settledText: "umm, the thing at the", inProgressText: "")
        )

        // When
        await sut.onStepAppear()

        // Then
        #expect(sut.step == .notUnderstood)
    }

    @Test
    func onStepAppear_movesToConfirmWithTheWordsInWhat_whenTheParserFails() async throws {
        // Given
        let said: String = "Lunch twelve dollars"
        let sut: VoiceViewModel = try await makeSUT(
            parser: FakeExpenseParser(error: CancellationError()),
            step: .understanding,
            transcript: Transcript(settledText: said, inProgressText: "")
        )

        // When
        await sut.onStepAppear()

        // Then
        #expect(sut.step == .confirm)
        #expect(sut.heardExpenses.first?.draft.title == said)
    }

    // MARK: - Confirm

    @Test
    func onViewAppear_putsAnExpenseWithoutCategoryOnOther() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT(heardExpenses: [dinner(amount: 42.5)])

        // When
        await sut.onViewAppear()

        // Then
        let other: ExpenseCategory? = sut.categories.first(where: \.isOther)
        #expect(sut.heardExpenses.first?.draft.categoryID == other?.id)
    }

    @Test
    func canSave_isFalse_whenAnAmountIsMissing() async throws {
        // When
        let sut: VoiceViewModel = try await makeSUT(heardExpenses: [dinner(amount: nil)])

        // Then
        #expect(!sut.canSave)
    }

    @Test
    func canSave_isTrue_onceTheMissingAmountIsTyped() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT(heardExpenses: [dinner(amount: nil)])

        // When
        sut.heardExpenses[0].amountText = "18"

        // Then
        #expect(sut.canSave)
    }

    @Test
    func onUserDidTapSave_storesTheExpense() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let sut: VoiceViewModel = try await makeSUT(
            repositories: repositories,
            heardExpenses: [dinner(amount: 42.5)]
        )
        await sut.onViewAppear()

        // When
        let didSave: Bool = await sut.onUserDidTapSave()

        // Then
        let saved: [Expense] = try await repositories.expenses.allExpenses()
        #expect(didSave)
        #expect(saved.map(\.title) == ["Dinner"])
        #expect(saved.first?.amount == 42.5)
    }

    @Test
    func onUserDidTapSayAgain_dropsWhatWasHeardAndListensAgain() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT(
            step: .confirm,
            transcript: Transcript(settledText: "Dinner", inProgressText: ""),
            heardExpenses: [dinner(amount: 42.5)]
        )

        // When
        sut.onUserDidTapSayAgain()

        // Then
        #expect(sut.step == .listening)
        #expect(sut.transcript.isEmpty)
        #expect(sut.heardExpenses.isEmpty)
    }

    @Test
    func onUserDidTapTryAgain_dropsWhatWasHeardAndListensAgain() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT(
            step: .notUnderstood,
            transcript: Transcript(settledText: "umm, the thing at the", inProgressText: "")
        )

        // When
        sut.onUserDidTapTryAgain()

        // Then
        #expect(sut.step == .listening)
        #expect(sut.transcript.isEmpty)
    }

    // MARK: - Helpers

    private func makeSUT(
        repositories: Repositories? = nil,
        transcriber: any SpeechTranscriber = FakeSpeechTranscriber(),
        parser: any ExpenseParser = FakeExpenseParser(),
        step: ListeningStep = .listening,
        transcript: Transcript = .empty,
        heardExpenses: [HeardExpense] = []
    ) async throws -> VoiceViewModel {
        let store: Repositories
        if let repositories {
            store = repositories
        } else {
            store = try await Repositories.inMemory()
        }
        return VoiceViewModel(
            repositories: store,
            transcriber: transcriber,
            parser: parser,
            step: step,
            transcript: transcript,
            heardExpenses: heardExpenses
        )
    }

    private func dinner(amount: Decimal?) -> HeardExpense {
        HeardExpense(
            draft: ExpenseDraft(
                title: "Dinner",
                amount: amount,
                currencyCode: "USD"
            )
        )
    }
}
