import Foundation
import SaidspendRepository

@Observable
final class VoiceViewModel {
    private(set) var step: VoiceStep
    private(set) var transcript: VoiceTranscript

    /// How loud the mic has been lately, oldest first, each from 0 (silence) to 1.
    private(set) var audioLevels: [Double]

    /// The expenses on the Confirm step. Always a list; one expense is a list of one (docs/VOICE.md).
    var heardExpenses: [HeardExpense]

    private(set) var categories: [ExpenseCategory] = []
    private(set) var isSaving: Bool = false

    private let repositories: Repositories

    init(
        repositories: Repositories,
        step: VoiceStep = .listening,
        transcript: VoiceTranscript = .empty,
        audioLevels: [Double] = [],
        heardExpenses: [HeardExpense] = []
    ) {
        self.repositories = repositories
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

    // Stop with no words goes to "Didn't catch that" (docs/VOICE.md).
    func onUserDidTapStop() {
        step = transcript.isEmpty ? .notUnderstood : .understanding
    }

    // Drops what was heard and listens again.
    func onUserDidTapSayAgain() {
        heardExpenses = []
        transcript = .empty
        audioLevels = []
        step = .listening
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
}
