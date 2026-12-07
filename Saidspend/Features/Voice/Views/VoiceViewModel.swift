import Foundation
import SaidspendRepository

@Observable
final class VoiceViewModel {
    private(set) var step: ListeningStep
    private(set) var transcript: Transcript

    /// How loud the mic has been lately, oldest first, each from 0 (silence) to 1.
    private(set) var audioLevels: [Double]

    /// The expenses on the Confirm step. Always a list; one expense is a list of one (docs/VOICE.md).
    var heardExpenses: [HeardExpense]

    private(set) var categories: [ExpenseCategory] = []
    private(set) var isSaving: Bool = false

    private let repositories: Repositories
    private let transcriber: any SpeechTranscriber
    private let parser: any ExpenseParser
    private var isListening: Bool = false

    // As many as the waveform shows.
    private static let audioLevelCount: Int = 40

    init(
        repositories: Repositories,
        transcriber: any SpeechTranscriber = NotReadySpeechTranscriber(),
        parser: any ExpenseParser = NotReadyExpenseParser(),
        step: ListeningStep = .listening,
        transcript: Transcript = .empty,
        audioLevels: [Double] = [],
        heardExpenses: [HeardExpense] = []
    ) {
        self.repositories = repositories
        self.transcriber = transcriber
        self.parser = parser
        self.step = step
        self.transcript = transcript
        self.audioLevels = audioLevels
        self.heardExpenses = heardExpenses
    }

    var canSave: Bool {
        !heardExpenses.isEmpty && heardExpenses.allSatisfy(\.draft.isComplete) && !isSaving
    }

    // Loads the category list, and puts any expense without a category on Other.
    func onViewAppear() async {
        do {
            categories = try await repositories.categories.categories()
            let otherID: ExpenseCategory.ID? = categories.first(where: \.isOther)?.id
            for index in heardExpenses.indices where heardExpenses[index].draft.categoryID == nil {
                heardExpenses[index].draft.categoryID = otherID
            }
        } catch {
            assertionFailure("Couldn't load categories: \(error)")
        }
    }

    // Runs the current step's work. The view calls it from `.task(id: step)`, so moving
    // to another step, or closing the sheet, cancels it. Leaving Listening turns the mic off.
    func onStepAppear() async {
        switch step {
        case .listening:
            await listen()
        case .understanding:
            await understand()
        case .confirm, .notUnderstood, .error:
            break
        }
    }

    func onUserDidTapStop() {
        guard step == .listening else {
            return
        }
        finishListening()
    }

    func onUserDidTapSayAgain() {
        listenAgain()
    }

    func onUserDidTapTryAgain() {
        listenAgain()
    }

    // Returns true once every expense is stored, so the view can close the sheet.
    func onUserDidTapSave() async -> Bool {
        guard canSave else {
            return false
        }
        isSaving = true
        defer {
            isSaving = false
        }
        do {
            for heardExpense in heardExpenses {
                try await repositories.expenses.save(heardExpense.draft)
            }
            return true
        } catch {
            assertionFailure("Couldn't save expense: \(error)")
            return false
        }
    }

    // MARK: - Helpers

    private func listen() async {
        // A second start while one is starting or running is ignored (docs/VOICE.md).
        guard !isListening else {
            return
        }
        isListening = true
        defer {
            isListening = false
        }
        let updates: AsyncStream<TranscriberUpdate>
        do {
            updates = try await transcriber.start()
        } catch {
            step = .error(error)
            return
        }
        // Runs once for each update as the transcriber sends it, and waits in between.
        // The loop finishes in two ways:
        // - the transcriber ends the stream, such as a call cutting in, or
        // - this task is cancelled, because the step changed (Stop) or the sheet closed.
        //   Cancelling a task makes `for await` on an `AsyncStream` stop waiting and exit.
        for await update in updates {
            apply(update)
        }
        // Here the loop has finished; `Task.isCancelled` tells the two ways apart.
        if Task.isCancelled {
            await transcriber.stop()
        } else {
            // The session ended by itself, such as a call cutting in: keep the words and
            // carry on as if Stop was tapped (docs/VOICE.md).
            finishListening()
        }
    }

    private func apply(_ update: TranscriberUpdate) {
        switch update {
        case .transcript(let newTranscript):
            transcript = newTranscript
        case .audioLevel(let level):
            audioLevels.append(level)
            if audioLevels.count > Self.audioLevelCount {
                audioLevels.removeFirst(audioLevels.count - Self.audioLevelCount)
            }
        }
    }

    // No words goes to "Didn't catch that" (docs/VOICE.md).
    private func finishListening() {
        step = transcript.isEmpty ? .notUnderstood : .understanding
    }

    private func understand() async {
        let text: String = transcript.fullText
        do {
            let spokenExpenses: [SpokenExpense] = try await parser.parse(text)
            guard !Task.isCancelled else {
                return
            }
            if spokenExpenses.isEmpty {
                step = .notUnderstood
            } else {
                heardExpenses = spokenExpenses.map { spokenExpense in
                    heardExpense(from: spokenExpense, spokenText: text)
                }
                step = .confirm
            }
        } catch {
            guard !Task.isCancelled else {
                return
            }
            // The model failed: open the card with the words in What, so it's never a
            // dead end (docs/VOICE.md).
            heardExpenses = [
                HeardExpense(draft: ExpenseDraft(title: text, source: .voice, spokenText: text)),
            ]
            step = .confirm
        }
    }

    // Until #34 works out amounts, dates and categories, only the words that need no
    // working out are used: the amount stays empty and the date is today.
    private func heardExpense(from spokenExpense: SpokenExpense, spokenText: String) -> HeardExpense {
        HeardExpense(draft: ExpenseDraft(
            title: spokenExpense.what,
            place: spokenExpense.place ?? "",
            source: .voice,
            spokenText: spokenText
        ))
    }

    // Drops what was heard and listens again.
    private func listenAgain() {
        heardExpenses = []
        transcript = .empty
        audioLevels = []
        step = .listening
    }
}
