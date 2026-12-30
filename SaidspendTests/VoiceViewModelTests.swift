import CoreNavigation
import CoreVoice
import Foundation
import SaidspendModels
import SaidspendPreviews
import SaidspendRepository
import SaidspendTestSupport
import Testing
@testable import Saidspend

@MainActor
@Suite("Voice view model", .tags(.voice))
struct VoiceViewModelTests {
    // MARK: - Steps

    @Test
    func init_startsOnListening() async throws {
        // When
        let sut: VoiceViewModel = try await makeSUT()

        // Then
        #expect(sut.step == .listening)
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

    // MARK: - Type instead

    @Test
    func onUserDidTapTypeInstead_swapsVoiceForManualEntry() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT()
        let router: Router = Router()
        router.addExpenseSheet = .voice

        // When
        sut.onUserDidTapTypeInstead(router: router)

        // Then
        #expect(router.addExpenseSheet == .manualEntry)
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
    func canSave_isFalse_whenADateCouldntBeRead() async throws {
        // When
        let sut: VoiceViewModel = try await makeSUT(heardExpenses: [dinner(amount: 42.5, wasDateRead: false)])

        // Then
        #expect(!sut.canSave)
    }

    @Test
    func canSave_isTrue_onceADateIsPicked() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT(heardExpenses: [dinner(amount: 42.5, wasDateRead: false)])

        // When
        sut.heardExpenses[0].draft.date = Date(timeIntervalSince1970: 0)

        // Then
        #expect(sut.canSave)
    }

    @Test
    func onUserDidTapChooseDate_opensTheCalendarForThatExpense() async throws {
        // Given
        let dinner: HeardExpense = dinner(amount: 42.5, wasDateRead: false)
        let sut: VoiceViewModel = try await makeSUT(heardExpenses: [dinner])

        // When
        sut.onUserDidTapChooseDate(for: dinner.id)

        // Then
        #expect(sut.heardExpenseChoosingDate?.id == dinner.id)
    }

    @Test
    func onUserDidChooseDate_setsTheDateAndClosesTheCalendar() async throws {
        // Given
        let dinner: HeardExpense = dinner(amount: 42.5, wasDateRead: false)
        let sut: VoiceViewModel = try await makeSUT(heardExpenses: [dinner])
        sut.onUserDidTapChooseDate(for: dinner.id)

        // When
        sut.onUserDidChooseDate(dinner.draft.date, for: dinner.id)

        // Then
        #expect(sut.heardExpenses.first?.date == dinner.draft.date)
        #expect(sut.heardExpenseChoosingDate == nil)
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
    func onUserDidTapSave_storesTheSourceAndTheSpokenText() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let sut: VoiceViewModel = try await makeSUT(
            repositories: repositories,
            heardExpenses: [dinner(amount: 42.5)]
        )
        await sut.onViewAppear()

        // When
        _ = await sut.onUserDidTapSave()

        // Then
        let saved: [Expense] = try await repositories.expenses.allExpenses()
        #expect(saved.map(\.source) == [.voice])
        #expect(saved.first?.spokenText == "Forty-two fifty on dinner")
    }

    @Test
    func onUserDidTapSave_storesEveryExpense_whenSeveralWereHeard() async throws {
        // Given
        let repositories: Repositories = try await Repositories.inMemory()
        let expenseParser: FakeExpenseParser = FakeExpenseParser()
        let sut: VoiceViewModel = try await makeSUT(
            repositories: repositories,
            step: .understanding,
            expenseParser: expenseParser
        )
        expenseParser.answer(with: [dinner(amount: 42.5), gas(amount: 30)])
        await sut.onStepAppear()

        // When
        let didSave: Bool = await sut.onUserDidTapSave()

        // Then
        let saved: [Expense] = try await repositories.expenses.allExpenses()
        #expect(didSave)
        #expect(Set(saved.map(\.title)) == ["Dinner", "Gas"])
    }

    @Test
    func onUserDidTapRemove_removesOnlyThatExpense() async throws {
        // Given
        let dinner: HeardExpense = dinner(amount: 42.5)
        let gas: HeardExpense = gas(amount: 30)
        let sut: VoiceViewModel = try await makeSUT(heardExpenses: [dinner, gas])

        // When
        sut.onUserDidTapRemove(dinner.id)

        // Then
        #expect(sut.heardExpenses.map(\.id) == [gas.id])
        #expect(!sut.hasSeveralExpenses)
        #expect(sut.hasChanges)
    }

    @Test
    func onUserDidTapRemove_keepsTheLastExpense() async throws {
        // Given
        let dinner: HeardExpense = dinner(amount: 42.5)
        let sut: VoiceViewModel = try await makeSUT(heardExpenses: [dinner])

        // When
        sut.onUserDidTapRemove(dinner.id)

        // Then
        #expect(sut.heardExpenses.map(\.id) == [dinner.id])
    }

    @Test
    func canSave_isTrue_onceTheIncompleteExpenseIsRemoved() async throws {
        // Given
        let gas: HeardExpense = gas(amount: nil)
        let sut: VoiceViewModel = try await makeSUT(heardExpenses: [dinner(amount: 42.5), gas])

        // When
        sut.onUserDidTapRemove(gas.id)

        // Then
        #expect(sut.canSave)
    }

    @Test
    func canSave_isFalse_whenOneOfSeveralIsIncomplete() async throws {
        // Given
        let expenseParser: FakeExpenseParser = FakeExpenseParser()
        let sut: VoiceViewModel = try await makeSUT(
            step: .understanding,
            expenseParser: expenseParser
        )
        expenseParser.answer(with: [dinner(amount: 42.5), gas(amount: nil)])

        // When
        await sut.onStepAppear()

        // Then
        #expect(!sut.canSave)
    }

    @Test
    func onHeardExpensesChange_marksAnExpenseLikeOneJustSaved() async throws {
        // Given
        let dinner: HeardExpense = dinner(amount: 42.5)
        let sut: VoiceViewModel = try await makeSUT(
            repositories: try await repositories(withSaved: dinner),
            heardExpenses: [dinner, gas(amount: 30)]
        )

        // When
        await sut.onHeardExpensesChange()

        // Then
        #expect(sut.possibleDuplicateIDs == [dinner.id])
    }

    @Test
    func onHeardExpensesChange_unmarksTheExpense_whenItsAmountIsEdited() async throws {
        // Given
        let dinner: HeardExpense = dinner(amount: 42.5)
        let sut: VoiceViewModel = try await makeSUT(
            repositories: try await repositories(withSaved: dinner),
            heardExpenses: [dinner]
        )
        await sut.onHeardExpensesChange()

        // When
        sut.heardExpenses[0].amountText = "18"
        await sut.onHeardExpensesChange()

        // Then
        #expect(sut.possibleDuplicateIDs.isEmpty)
    }

    @Test
    func canSave_isTrue_forAPossibleDuplicate() async throws {
        // Given
        let dinner: HeardExpense = dinner(amount: 42.5)
        let sut: VoiceViewModel = try await makeSUT(
            repositories: try await repositories(withSaved: dinner),
            heardExpenses: [dinner]
        )

        // When
        await sut.onHeardExpensesChange()

        // Then
        #expect(sut.canSave)
    }

    @Test
    func hasChanges_isFalse_whenConfirmOpens() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT(heardExpenses: [dinner(amount: 42.5)])

        // When
        await sut.onViewAppear()

        // Then
        #expect(!sut.hasChanges)
    }

    @Test
    func hasChanges_isTrue_whenAFieldIsEdited() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT(heardExpenses: [dinner(amount: 42.5)])
        await sut.onViewAppear()

        // When
        sut.heardExpenses[0].draft.place = "Sakura Sushi"

        // Then
        #expect(sut.hasChanges)
    }

    @Test
    func hasChanges_isFalse_whenTheEditIsUndone() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT(heardExpenses: [dinner(amount: 42.5)])
        await sut.onViewAppear()
        sut.heardExpenses[0].draft.place = "Sakura Sushi"

        // When
        sut.heardExpenses[0].draft.place = ""

        // Then
        #expect(!sut.hasChanges)
    }

    @Test
    func hasChanges_isTrue_onceAMissingDateIsChosen() async throws {
        // Given
        let dinner: HeardExpense = dinner(amount: 42.5, wasDateRead: false)
        let sut: VoiceViewModel = try await makeSUT(heardExpenses: [dinner])
        await sut.onViewAppear()

        // When
        sut.onUserDidChooseDate(dinner.draft.date, for: dinner.id)

        // Then
        #expect(sut.hasChanges)
    }

    @Test
    func hasChanges_isFalse_afterSayingItAgain() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT(heardExpenses: [dinner(amount: 42.5)])
        await sut.onViewAppear()
        sut.heardExpenses[0].draft.place = "Sakura Sushi"

        // When
        sut.onUserDidTapSayAgain()

        // Then
        #expect(!sut.hasChanges)
    }

    @Test
    func onUserDidAttemptDismiss_asksBeforeDiscarding() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT(heardExpenses: [dinner(amount: 42.5)])

        // When
        sut.onUserDidAttemptDismiss()

        // Then
        #expect(sut.isConfirmingDiscard)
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

    // MARK: - New category

    @Test
    func onUserDidCreateCategory_addsItBeforeOther() async throws {
        // Given
        let sut: VoiceViewModel = try await makeSUT()
        await sut.onViewAppear()
        let gym: ExpenseCategory = ExpenseCategory(
            name: "Gym",
            symbolName: "dumbbell",
            sortOrder: 8
        )

        // When
        sut.onUserDidCreateCategory(gym)

        // Then
        #expect(sut.categories.map(\.name).suffix(2) == ["Gym", "Other"])
    }

    // MARK: - Helpers

    private func makeSUT(
        repositories: Repositories? = nil,
        step: ListeningStep = .listening,
        transcript: Transcript = .empty,
        heardExpenses: [HeardExpense] = [],
        expenseParser: FakeExpenseParser = FakeExpenseParser()
    ) async throws -> VoiceViewModel {
        let store: Repositories
        if let repositories {
            store = repositories
        } else {
            store = try await Repositories.inMemory()
        }
        return VoiceViewModel(
            repositories: store,
            step: step,
            transcript: transcript,
            heardExpenses: heardExpenses,
            expenseParser: expenseParser
        )
    }

    private func repositories(withSaved heardExpense: HeardExpense) async throws -> Repositories {
        let repositories: Repositories = try await Repositories.inMemory()
        try await repositories.expenses.save(heardExpense.draft)
        return repositories
    }

    private func dinner(
        amount: Decimal?,
        wasDateRead: Bool = true
    ) -> HeardExpense {
        HeardExpense(
            draft: ExpenseDraft(
                title: "Dinner",
                amount: amount,
                currencyCode: "USD",
                source: .voice,
                spokenText: "Forty-two fifty on dinner"
            ),
            wasDateRead: wasDateRead
        )
    }

    private func gas(amount: Decimal?) -> HeardExpense {
        HeardExpense(
            draft: ExpenseDraft(
                title: "Gas",
                amount: amount,
                currencyCode: "USD",
                source: .voice
            )
        )
    }
}
