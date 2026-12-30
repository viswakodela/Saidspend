import CoreVoice
import Foundation
import SaidspendModels
import SaidspendPreviews
import SaidspendRepository
import SaidspendTestSupport
import Testing
@testable import Saidspend

// The time limits, interruptions and leaving the app. Nothing here waits on real time:
// `ManualClock` moves only when a test advances it, and `FakeSpeechListener` and
// `FakeExpenseParser` stand in for the mic and the model.
//
// `onStepAppear()` runs until its step is over, so tests that move the clock run it in a Task
// and cancel it at the end, as the view does when the step changes. Before advancing, they wait
// for the timers to start: `started` starts two (silence and the 60 s limit), and each new
// word starts one more. The time limit fails a test whose change never comes.
@MainActor
@Suite("Voice timing", .tags(.voice), .timeLimit(.minutes(1)))
struct VoiceTimingTests {
    private let clock: ManualClock = ManualClock()
    private let speechListener: FakeSpeechListener = FakeSpeechListener()
    private let expenseParser: FakeExpenseParser = FakeExpenseParser()

    // MARK: - Silence

    @Test
    func silence_showsNotUnderstood_whenNothingWasHeard() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT()
        let listening: Task<Void, Never> = Task {
            await sut.onStepAppear()
        }
        defer {
            listening.cancel()
        }
        speechListener.send(.started)
        await clock.waitForSleeps(2)

        // When
        clock.advance(by: .seconds(5))
        await waitForChange { sut.step != .listening }

        // Then
        #expect(sut.step == .notUnderstood)
    }

    @Test
    func silence_movesToUnderstanding_whenSomethingWasHeard() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT()
        let listening: Task<Void, Never> = Task {
            await sut.onStepAppear()
        }
        defer {
            listening.cancel()
        }
        speechListener.send(.started)
        speechListener.hear("Lunch twelve dollars")
        await clock.waitForSleeps(3)

        // When
        clock.advance(by: .seconds(5))
        await waitForChange { sut.step != .listening }

        // Then
        #expect(sut.step == .understanding)
        #expect(sut.transcript.fullText == "Lunch twelve dollars")
    }

    @Test
    func newWords_startTheSilenceLimitOver() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT()
        let listening: Task<Void, Never> = Task {
            await sut.onStepAppear()
        }
        defer {
            listening.cancel()
        }
        speechListener.send(.started)
        await clock.waitForSleeps(2)
        clock.advance(by: .seconds(4))

        // When
        speechListener.hear("Lunch")
        await clock.waitForSleeps(3)

        // Then
        #expect(clock.pendingDeadlines == [.seconds(9), .seconds(60)])
        #expect(sut.step == .listening)
    }

    @Test
    func settlingTheSameWords_doesntStartTheSilenceLimitOver() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT()
        let listening: Task<Void, Never> = Task {
            await sut.onStepAppear()
        }
        defer {
            listening.cancel()
        }
        speechListener.send(.started)
        speechListener.hear("Lunch")
        await clock.waitForSleeps(3)
        clock.advance(by: .seconds(4))
        speechListener.send(.heard(Transcript(settledText: "Lunch", inProgressText: "")))
        await waitForChange { sut.transcript.settledText == "Lunch" }

        // When
        clock.advance(by: .seconds(1))
        await waitForChange { sut.step != .listening }

        // Then
        #expect(sut.step == .understanding)
    }

    @Test
    func noiseWithoutWords_doesntStartTheSilenceLimitOver() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT()
        let listening: Task<Void, Never> = Task {
            await sut.onStepAppear()
        }
        defer {
            listening.cancel()
        }
        speechListener.send(.started)
        await clock.waitForSleeps(2)
        clock.advance(by: .seconds(4))
        speechListener.send(.level(0.8))
        await waitForChange { sut.audioLevels == [0.8] }

        // When
        clock.advance(by: .seconds(1))
        await waitForChange { sut.step != .listening }

        // Then
        #expect(sut.step == .notUnderstood)
    }

    @Test
    func timeLimits_dontStart_beforeTheMicIsOn() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT()
        speechListener.finish(throwing: ListeningError.microphoneOff)

        // When
        await sut.onStepAppear()

        // Then
        #expect(clock.pendingDeadlines.isEmpty)
        #expect(sut.step == .error(.microphoneOff))
    }

    // MARK: - Waveform

    @Test
    func levels_keepOnlyTheLatest_whenThereAreMoreThanBars() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT()
        let levels: [Double] = (1...50).map { Double($0) / 50 }
        let listening: Task<Void, Never> = Task {
            await sut.onStepAppear()
        }
        defer {
            listening.cancel()
        }

        // When
        for level in levels {
            speechListener.send(.level(level))
        }
        await waitForChange { sut.audioLevels.last == levels.last }

        // Then
        #expect(sut.audioLevels == Array(levels.suffix(40)))
    }

    // MARK: - Listening limit

    @Test
    func listening_stopsAfterAMinute_whileTheUserKeepsTalking() async throws {
        // Given: a new word every 4 s, so silence never ends it. After 56 s the silence limit
        // is at 61 s.
        let sut: VoiceViewModel = try await makeSUT()
        let listening: Task<Void, Never> = Task {
            await sut.onStepAppear()
        }
        defer {
            listening.cancel()
        }
        speechListener.send(.started)
        await clock.waitForSleeps(2)
        for wordCount in 1...14 {
            clock.advance(by: .seconds(4))
            speechListener.hear("word \(wordCount)")
            await clock.waitForSleeps(2 + wordCount)
        }

        // When
        clock.advance(by: .seconds(4))
        await waitForChange { sut.step != .listening }

        // Then
        #expect(sut.step == .understanding)
    }

    // MARK: - Interruptions

    @Test
    func interruption_movesToUnderstanding_whenSomethingWasHeard() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT()
        speechListener.send(.started)
        speechListener.hear("Lunch twelve dollars")
        speechListener.send(.interrupted)

        // When
        await sut.onStepAppear()

        // Then
        #expect(sut.step == .understanding)
        #expect(sut.transcript.fullText == "Lunch twelve dollars")
    }

    @Test
    func interruption_showsNotUnderstood_whenNothingWasHeard() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT()
        speechListener.send(.started)
        speechListener.send(.interrupted)

        // When
        await sut.onStepAppear()

        // Then
        #expect(sut.step == .notUnderstood)
    }

    @Test
    func listeningFailure_keepsTheWords_whenSomethingWasHeard() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT()
        speechListener.send(.started)
        speechListener.hear("Lunch twelve dollars")
        speechListener.finish(throwing: TestError())

        // When
        await sut.onStepAppear()

        // Then
        #expect(sut.step == .understanding)
    }

    // MARK: - Missing speech model

    @Test
    func listening_showsNotReady_whenTheSpeechModelIsMissing() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT()
        speechListener.finish(throwing: ListeningError.notReady)

        // When
        await sut.onStepAppear()

        // Then
        #expect(sut.step == .error(.notReady))
    }

    // MARK: - Leaving the app

    @Test
    func onUserDidLeaveApp_keepsTheWords_whenSomethingWasHeard() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT(transcript: lunch)

        // When
        sut.onUserDidLeaveApp()

        // Then
        #expect(sut.step == .understanding)
        #expect(sut.stepToRun == nil)
    }

    @Test
    func onUserDidLeaveApp_showsNotUnderstood_whenNothingWasHeard() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT()

        // When
        sut.onUserDidLeaveApp()

        // Then
        #expect(sut.step == .notUnderstood)
    }

    @Test
    func onUserDidReturnToApp_runsUnderstanding() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT(transcript: lunch)
        sut.onUserDidLeaveApp()

        // When
        sut.onUserDidReturnToApp()

        // Then
        #expect(sut.stepToRun == .understanding)
    }

    @Test
    func onUserDidLeaveApp_staysOnConfirm() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT(step: .confirm)

        // When
        sut.onUserDidLeaveApp()

        // Then
        #expect(sut.step == .confirm)
    }

    // MARK: - Understanding limit

    @Test
    func understanding_opensConfirm_whenTheModelAnswersInTime() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT(step: .understanding, transcript: lunch)
        expenseParser.answer(with: [parsedLunch])

        // When
        await sut.onStepAppear()

        // Then
        #expect(sut.step == .confirm)
        #expect(sut.heardExpenses.map(\.draft.title) == ["Lunch"])
        #expect(clock.pendingDeadlines.isEmpty)
    }

    @Test
    func understanding_opensConfirmWithTheTranscriptInWhat_whenTheModelTakesTooLong() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT(step: .understanding, transcript: lunch)
        let understanding: Task<Void, Never> = Task {
            await sut.onStepAppear()
        }
        defer {
            understanding.cancel()
        }
        await clock.waitForSleeps(1)

        // When
        clock.advance(by: .seconds(10))
        await waitForChange { sut.step != .understanding }

        // Then
        #expect(sut.step == .confirm)
        #expect(sut.heardExpenses.map(\.draft.title) == ["Lunch twelve dollars"])
        #expect(sut.heardExpenses.first?.draft.amount == nil)
        #expect(!sut.hasChanges)
    }

    @Test
    func understanding_ignoresAnAnswerThatComesTooLate() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT(step: .understanding, transcript: lunch)
        let understanding: Task<Void, Never> = Task {
            await sut.onStepAppear()
        }
        await clock.waitForSleeps(1)
        clock.advance(by: .seconds(10))
        await waitForChange { sut.step == .confirm }

        // When
        expenseParser.answer(with: [parsedLunch])
        await understanding.value

        // Then
        #expect(sut.heardExpenses.map(\.draft.title) == ["Lunch twelve dollars"])
    }

    // MARK: - Helpers

    private struct TestError: Error {}

    private let lunch: Transcript = Transcript(
        settledText: "Lunch twelve dollars",
        inProgressText: ""
    )

    private let parsedLunch: HeardExpense = HeardExpense(
        draft: ExpenseDraft(
            title: "Lunch",
            amount: 12,
            currencyCode: "USD",
            source: .voice
        )
    )

    private func makeSUT(
        step: ListeningStep = .listening,
        transcript: Transcript = .empty
    ) async throws -> VoiceViewModel {
        VoiceViewModel(
            repositories: try await Repositories.inMemory(),
            step: step,
            transcript: transcript,
            speechListener: speechListener,
            expenseParser: expenseParser,
            clock: clock
        )
    }
}
