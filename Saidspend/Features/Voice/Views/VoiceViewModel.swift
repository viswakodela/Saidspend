import CoreNavigation
import CoreVoice
import Foundation
import SaidspendRepository
import SaidspendShared

@Observable
final class VoiceViewModel {
    private(set) var step: ListeningStep
    private(set) var transcript: Transcript

    /// How loud the mic has been lately, oldest first, each from 0 (silence) to 1.
    private(set) var audioLevels: [Double]

    /// The expenses on the Confirm step. Always a list; one expense is a list of one (docs/VOICE.md).
    var heardExpenses: [HeardExpense]

    /// The expense whose date the user is choosing, while the calendar is open.
    var heardExpenseChoosingDate: HeardExpense?

    /// The expenses that look like one saved in the last few minutes, so their cards say so.
    private(set) var possibleDuplicateIDs: Set<HeardExpense.ID> = []

    /// True while the "Discard this expense?" alert is showing.
    var isConfirmingDiscard: Bool = false

    private(set) var categories: [ExpenseCategory] = []
    private(set) var isSaving: Bool = false

    // The expenses already stored, so saving again after one failed doesn't store them twice.
    private var savedIDs: Set<HeardExpense.ID> = []

    // The expenses as the Confirm step opened with them, to tell whether the user edited any.
    private var originalHeardExpenses: [HeardExpense]
    private let repositories: Repositories
    private let speechListener: any SpeechListening
    private let expenseParser: any ExpenseParsing

    // Every time limit waits on this clock, so tests can move time by hand.
    private let clock: any Clock<Duration>

    private static let silenceLimit: Duration = .seconds(5)
    private static let listeningLimit: Duration = .seconds(60)
    private static let understandingLimit: Duration = .seconds(10)

    // Ends listening when no new words come. Starts over with each new word.
    @ObservationIgnored private var silenceTimer: Task<Void, Never>?

    // Ends listening however much is being said.
    @ObservationIgnored private var listeningTimer: Task<Void, Never>?

    private var isAppInBackground: Bool = false

    // "Today" for "yesterday" and "on Tuesday": when the user started speaking, so a sentence
    // begun at 11:59 PM keeps that day (docs/VOICE.md).
    private var startedListeningAt: Date = .now

    init(
        repositories: Repositories,
        step: ListeningStep = .listening,
        transcript: Transcript = .empty,
        audioLevels: [Double] = [],
        heardExpenses: [HeardExpense] = [],
        speechListener: any SpeechListening = SpeechListener(),
        expenseParser: any ExpenseParsing = HeardExpenseParser(),
        clock: any Clock<Duration> = ContinuousClock()
    ) {
        self.repositories = repositories
        self.step = step
        self.transcript = transcript
        self.audioLevels = audioLevels
        self.heardExpenses = heardExpenses
        originalHeardExpenses = heardExpenses
        self.speechListener = speechListener
        self.expenseParser = expenseParser
        self.clock = clock
    }

    /// The step whose work should be running, or nil while the app is in the background.
    /// iOS pauses the app there, which would use up the time limit for understanding.
    var stepToRun: ListeningStep? {
        isAppInBackground ? nil : step
    }

    // True once anything on the Confirm step differs from how it opened, so swiping the
    // sheet down asks before throwing the edits away.
    var hasChanges: Bool {
        heardExpenses != originalHeardExpenses
    }

    var canSave: Bool {
        !heardExpenses.isEmpty && heardExpenses.allSatisfy(\.isComplete) && !isSaving
    }

    /// True when each card says which expense it is and can be removed.
    var hasSeveralExpenses: Bool {
        heardExpenses.count > 1
    }

    // Loads the category list, and puts any expense without a category on Other.
    func onViewAppear() async {
        do {
            categories = try await repositories.categories.categories()
            putUncategorizedOnOther()
        } catch {
            assertionFailure("Couldn't load categories: \(error)")
        }
    }

    /// The view model for the form that New Category… opens.
    func makeCategoryFormViewModel() -> CategoryFormViewModel {
        CategoryFormViewModel(repositories: repositories)
    }

    /// Adds a category made from the Category menu, so the menu can show it as picked.
    func onUserDidCreateCategory(_ category: ExpenseCategory) {
        categories = categories.adding(category)
    }

    // Runs when Confirm opens and after each edit, since the amount or place may have changed.
    func onHeardExpensesChange() async {
        var duplicateIDs: Set<HeardExpense.ID> = []
        do {
            for heardExpense in heardExpenses {
                let duplicates: [Expense] = try await repositories.expenses.possibleDuplicates(of: heardExpense.draft)
                if !duplicates.isEmpty {
                    duplicateIDs.insert(heardExpense.id)
                }
            }
        } catch {
            assertionFailure("Couldn't look for duplicates: \(error)")
        }
        // A newer edit cancels this check and starts its own.
        guard !Task.isCancelled else {
            return
        }
        possibleDuplicateIDs = duplicateIDs
    }

    // Runs the current step's work. The view calls it from `.task(id: stepToRun)`, so
    // moving to another step, leaving the app or closing the sheet cancels it, and cancelling
    // turns the mic off. Coming back to the app starts Understanding again.
    func onStepAppear() async {
        guard let stepToRun else {
            return
        }
        switch stepToRun {
        case .listening:
            await listen()
        case .understanding:
            await understand()
        case .confirm, .notUnderstood, .error:
            break
        }
    }

    // Stop with no words goes to "Didn't catch that" (docs/VOICE.md).
    func onUserDidTapStop() {
        finishListening()
    }

    // Leaving the app while listening ends it like a call does: the words are kept.
    func onUserDidLeaveApp() {
        isAppInBackground = true
        finishListening()
    }

    func onUserDidReturnToApp() {
        isAppInBackground = false
    }

    func onUserDidTapSayAgain() {
        listenAgain()
    }

    func onUserDidTapTryAgain() {
        listenAgain()
    }

    // Swaps the voice sheet for manual entry. What was said is dropped (docs/VOICE.md).
    func onUserDidTapTypeInstead(router: Router) {
        router.addExpenseSheet = .manualEntry
    }

    func onUserDidTapChooseDate(for id: HeardExpense.ID) {
        heardExpenseChoosingDate = heardExpenses.first { heardExpense in
            heardExpense.id == id
        }
    }

    func onUserDidChooseDate(
        _ date: Date,
        for id: HeardExpense.ID
    ) {
        if let index = heardExpenses.firstIndex(where: { $0.id == id }) {
            heardExpenses[index].choose(date: date)
        }
        heardExpenseChoosingDate = nil
    }

    // The last card can't be removed; Discard is for that.
    func onUserDidTapRemove(_ id: HeardExpense.ID) {
        guard hasSeveralExpenses else {
            return
        }
        heardExpenses.removeAll { heardExpense in
            heardExpense.id == id
        }
    }

    // Swiping the sheet down with unsaved edits asks before throwing them away.
    func onUserDidAttemptDismiss() {
        isConfirmingDiscard = true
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
            for heardExpense in heardExpenses where !savedIDs.contains(heardExpense.id) {
                try await repositories.expenses.save(heardExpense.draft)
                savedIDs.insert(heardExpense.id)
            }
            return true
        } catch {
            assertionFailure("Couldn't save expense: \(error)")
            return false
        }
    }

    // MARK: - Helpers

    private func listen() async {
        defer {
            silenceTimer?.cancel()
            listeningTimer?.cancel()
        }
        do {
            // Runs once for each event, and waits in between. It ends when this task is
            // cancelled (the step changed, or the sheet closed).
            for try await event in speechListener.events() {
                guard step == .listening else {
                    return
                }
                switch event {
                case .started:
                    startedListeningAt = .now
                    restartSilenceTimer()
                    listeningTimer = timer(for: Self.listeningLimit, onEnd: finishListening)
                case .heard(let heard):
                    let hasNewWords: Bool = heard.fullText != transcript.fullText
                    transcript = heard
                    // The model settling words it already sent isn't the user speaking.
                    if hasNewWords {
                        restartSilenceTimer()
                    }
                case .level(let level):
                    // Doesn't restart the silence timer: background noise isn't words.
                    addAudioLevel(level)
                case .interrupted:
                    finishListening()
                    return
                }
            }
            guard !Task.isCancelled else {
                return
            }
            finishListening()
        } catch let error as ListeningError {
            guard step == .listening else {
                return
            }
            step = .error(error)
        } catch {
            guard !Task.isCancelled, step == .listening else {
                return
            }
            logVoice("listening failed: \(error)")
            // Words already heard are kept, as in an interruption.
            if transcript.isEmpty {
                step = .error(.notReady)
            } else {
                finishListening()
            }
        }
    }

    // Keeps only as many levels as the waveform has bars.
    private func addAudioLevel(_ level: Double) {
        audioLevels = Array((audioLevels + [level]).suffix(WaveformView.barCount))
    }

    // Every way listening can end goes through here: Stop, silence, the 60 s limit, an
    // interruption or leaving the app. Words go on to Understanding; none gives
    // "Didn't catch that" (docs/VOICE.md).
    private func finishListening() {
        guard step == .listening else {
            return
        }
        step = transcript.isEmpty ? .notUnderstood : .understanding
    }

    private func restartSilenceTimer() {
        silenceTimer?.cancel()
        silenceTimer = timer(for: Self.silenceLimit, onEnd: finishListening)
    }

    // Calls `onEnd` once `limit` has passed, unless the returned task is cancelled first.
    private func timer(
        for limit: Duration,
        onEnd: @escaping @MainActor () -> Void
    ) -> Task<Void, Never> {
        Task {
            do {
                try await clock.sleep(for: limit)
            } catch {
                return
            }
            guard !Task.isCancelled else {
                return
            }
            onEnd()
        }
    }

    // Asks the on-device model for the expenses in what was said. Nothing found goes to
    // "Didn't catch that"; a model that fails or takes too long opens the card with the words
    // in What, so it's never a dead end (docs/VOICE.md).
    private func understand() async {
        let spokenText: String = transcript.fullText
        let understandingTimer: Task<Void, Never> = timer(for: Self.understandingLimit) {
            logVoice("understanding took too long")
            self.showUnparsedOnConfirm(spokenText)
        }
        defer {
            understandingTimer.cancel()
        }
        await loadCategoriesIfNeeded()
        do {
            let expenses: [HeardExpense] = try await expenseParser.heardExpenses(
                in: spokenText,
                startedListeningAt: startedListeningAt,
                categories: categories
            )
            // Swiping the sheet down cancels this task; then nothing should change. The step
            // has moved on when the time limit already opened the card.
            guard !Task.isCancelled, step == .understanding else {
                return
            }
            guard !expenses.isEmpty else {
                step = .notUnderstood
                return
            }
            showOnConfirm(expenses)
        } catch {
            guard !Task.isCancelled else {
                return
            }
            logVoice("understanding failed: \(error)")
            showUnparsedOnConfirm(spokenText)
        }
    }

    private func showUnparsedOnConfirm(_ spokenText: String) {
        guard step == .understanding else {
            return
        }
        showOnConfirm([
            HeardExpense(
                unparsedText: spokenText,
                now: startedListeningAt
            ),
        ])
    }

    // Every expense gets a card: "twelve for lunch and thirty for gas" shows Lunch and Gas.
    private func showOnConfirm(_ expenses: [HeardExpense]) {
        heardExpenses = expenses
        originalHeardExpenses = expenses
        putUncategorizedOnOther()
        step = .confirm
    }

    // The model picks from the user's category names, so they're needed before it runs.
    private func loadCategoriesIfNeeded() async {
        guard categories.isEmpty else {
            return
        }
        do {
            categories = try await repositories.categories.categories()
        } catch {
            assertionFailure("Couldn't load categories: \(error)")
        }
    }

    // An expense the model couldn't place, or one from a failed answer, goes on Other.
    // The originals get it too, so it doesn't count as the user's edit.
    private func putUncategorizedOnOther() {
        let otherID: ExpenseCategory.ID? = categories.first(where: \.isOther)?.id
        for index in heardExpenses.indices where heardExpenses[index].draft.categoryID == nil {
            heardExpenses[index].draft.categoryID = otherID
        }
        for index in originalHeardExpenses.indices where originalHeardExpenses[index].draft.categoryID == nil {
            originalHeardExpenses[index].draft.categoryID = otherID
        }
    }

    // Drops what was heard and listens again.
    private func listenAgain() {
        heardExpenses = []
        originalHeardExpenses = []
        transcript = .empty
        audioLevels = []
        step = .listening
    }
}
