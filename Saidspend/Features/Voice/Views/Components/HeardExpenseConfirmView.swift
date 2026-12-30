import CoreVoice
import MobileDesignSystem
import SaidspendPreviews
import SaidspendRepository
import SaidspendShared
import SaidspendSharedUI
import SwiftUI

struct HeardExpenseConfirmView: View {
    @Bindable var viewModel: VoiceViewModel

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if viewModel.hasSeveralExpenses {
                scrollingCards
            } else {
                singleCard
            }
        }
        // Pinned to the bottom, so they move up with the keyboard and are never covered.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            buttons
        }
        .fillsBottomSheet(viewModel.hasSeveralExpenses)
        .animation(.default, value: viewModel.heardExpenses.count)
        .task {
            await viewModel.onViewAppear()
        }
        .task(id: viewModel.heardExpenses) {
            await viewModel.onHeardExpensesChange()
        }
        .bottomSheet(item: $viewModel.heardExpenseChoosingDate, height: .content) { choosing in
            DateChooserView(date: choosing.draft.date) { date in
                viewModel.onUserDidChooseDate(date, for: choosing.id)
            }
        }
    }

    // MARK: - Layouts

    // Scrolls only when it doesn't fit, which is while the keyboard is open.
    private var singleCard: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                youSaidCard
                header
                    .padding(.top, 20)
                if let heardExpense = viewModel.heardExpenses.first {
                    card(for: binding(for: heardExpense))
                        .padding(.top, 14)
                }
            }
            .padding(.bottom, 12)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
    }

    // The heading stays at the top while the cards scroll, and what was said scrolls away, so
    // there's room for a card above the keyboard.
    private var scrollingCards: some View {
        ScrollView {
            LazyVStack(
                alignment: .leading,
                spacing: 0,
                pinnedViews: .sectionHeaders
            ) {
                youSaidCard
                Section {
                    VStack(alignment: .leading, spacing: 28) {
                        ForEach(Array(viewModel.heardExpenses.enumerated()), id: \.element.id) { index, heardExpense in
                            VStack(alignment: .leading, spacing: 4) {
                                countRow(number: index + 1, for: heardExpense.id)
                                card(for: binding(for: heardExpense))
                            }
                        }
                    }
                    .padding(.bottom, 20)
                } header: {
                    header
                        .padding(.top, 20)
                        .padding(.bottom, 12)
                        .background(.elevatedBackground)
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
    }

    // MARK: - Pieces

    private var youSaidCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(.voiceConfirmYouSaid)
                .textStyle(.caption2(color: .secondaryLabel))
            Text(.voiceConfirmQuote(viewModel.transcript.fullText))
                .textStyle(.title3())
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.glassFill, in: .rect(cornerRadius: 22))
        .overlay {
            RoundedRectangle(cornerRadius: 22)
                .strokeBorder(.glassBorder, lineWidth: 1)
        }
    }

    // When the row is too narrow, "Filled on-device" goes so the heading stays on one line.
    private var header: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                heading
                Spacer(minLength: 8)
                filledOnDeviceLabel
                sayAgainButton
            }
            HStack(spacing: 12) {
                heading
                Spacer(minLength: 8)
                sayAgainButton
            }
        }
        .padding(.horizontal, 4)
    }

    private var heading: some View {
        Text(.voiceConfirmTitle)
            .textStyle(.headline(lineLimit: 1))
            .accessibilityAddTraits(.isHeader)
    }

    private var filledOnDeviceLabel: some View {
        HStack(spacing: 5) {
            Image(systemName: "sparkle")
                .accessibilityHidden(true)
            Text(.voiceConfirmFilledOnDevice)
        }
        .textStyle(.footnote(color: .secondaryLabel, lineLimit: 1))
    }

    private var sayAgainButton: some View {
        GlassIconButton(
            systemName: "mic",
            accessibilityLabel: String(localized: .voiceConfirmSayAgain),
            size: 40
        ) {
            viewModel.onUserDidTapSayAgain()
        }
    }

    // "Expense 1 of 2" and a button to remove it.
    private func countRow(
        number: Int,
        for id: HeardExpense.ID
    ) -> some View {
        HStack {
            Text(.voiceConfirmExpenseCount(number, viewModel.heardExpenses.count))
                .textStyle(.caption2(color: .secondaryLabel))
            Spacer()
            GlassIconButton(
                systemName: "trash",
                accessibilityLabel: String(localized: .voiceConfirmRemove(number)),
                size: 44
            ) {
                viewModel.onUserDidTapRemove(id)
            }
        }
        .padding(.leading, 4)
    }

    // Finds the expense by its id, not its place in the list: a field that's still being edited
    // when its card is removed would otherwise read past the end of the list.
    private func binding(for heardExpense: HeardExpense) -> Binding<HeardExpense> {
        Binding {
            viewModel.heardExpenses.first { $0.id == heardExpense.id } ?? heardExpense
        } set: { newValue in
            if let index = viewModel.heardExpenses.firstIndex(where: { $0.id == heardExpense.id }) {
                viewModel.heardExpenses[index] = newValue
            }
        }
    }

    private func card(for heardExpense: Binding<HeardExpense>) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            amountField(for: heardExpense)
            ExpenseFieldsCardView(
                draft: heardExpense.draft,
                categories: viewModel.categories,
                makeCategoryFormViewModel: viewModel.makeCategoryFormViewModel,
                onUserDidCreateCategory: viewModel.onUserDidCreateCategory,
                onUserDidTapChooseDate: chooseDateAction(for: heardExpense.wrappedValue)
            )
            .padding(.top, 16)
            fieldNotes(for: heardExpense.wrappedValue)
                .padding(.top, 6)
                .padding(.horizontal, 16)
        }
    }

    // The Date row asks for a date only while it's missing.
    private func chooseDateAction(for heardExpense: HeardExpense) -> (() -> Void)? {
        guard heardExpense.isDateMissing else {
            return nil
        }
        return {
            viewModel.onUserDidTapChooseDate(for: heardExpense.id)
        }
    }

    // A red line for each field still needed under the fields, or grey ones: where the date came
    // from, that it's in the future, and that it looks like an expense that was just saved.
    // Each red line goes once its field is filled in.
    private func fieldNotes(for heardExpense: HeardExpense) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if heardExpense.isTitleMissing {
                FieldError(String(localized: .voiceConfirmTitleMissingHint))
            }
            if let datePhrase = heardExpense.datePhrase {
                if heardExpense.isDateMissing {
                    FieldError(String(localized: .voiceConfirmDateNotRead(datePhrase)))
                } else if heardExpense.wasDateRead {
                    Text(.voiceConfirmDateFrom(datePhrase))
                        .textStyle(.footnote(color: .secondaryLabel))
                }
            }
            if !heardExpense.isDateMissing, heardExpense.draft.isInFuture() {
                Text(.manualEntryFutureDate)
                    .textStyle(.footnote(color: .secondaryLabel))
                    .fixedSize(horizontal: false, vertical: true)
            }
            if viewModel.possibleDuplicateIDs.contains(heardExpense.id) {
                Text(.voiceConfirmPossibleDuplicate)
                    .textStyle(.footnote(color: .secondaryLabel))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // When no amount was heard, the field is labelled as needed and asks for one.
    private func amountField(for heardExpense: Binding<HeardExpense>) -> some View {
        let wasAmountHeard: Bool = heardExpense.wrappedValue.wasAmountHeard
        let draft: ExpenseDraft = heardExpense.wrappedValue.draft
        return VStack(alignment: .leading, spacing: 6) {
            if !wasAmountHeard {
                Text(.voiceConfirmAmountNeeded)
                    .textStyle(.footnote(color: .secondaryLabel))
            }
            InputField(
                style: .amount(
                    currencySymbol: draft.currencySymbol,
                    placeholder: String(localized: CommonStrings.amountPlaceholder),
                    isHighlighted: !wasAmountHeard
                ),
                formatter: AmountInputFormatter(fractionDigits: draft.currencyFractionDigits),
                text: heardExpense.amountText
            )
            if heardExpense.wrappedValue.isAmountMissing {
                FieldError(String(localized: .voiceConfirmAmountMissingHint))
                    .padding(.horizontal, 12)
            }
        }
        .padding(.horizontal, 4)
    }

    private var buttons: some View {
        HStack(spacing: 10) {
            GlassButton(String(localized: .voiceConfirmDiscard), size: .large) {
                dismiss()
            }
            PrimaryButton(saveTitle) {
                save()
            }
            .disabled(!viewModel.canSave)
        }
        .padding(.top, 12)
        .padding(.bottom, 8)
        // Hides the card as it scrolls behind the buttons, and behind the keyboard's round corners.
        .background {
            Color.elevatedBackground
                .ignoresSafeArea(edges: .bottom)
        }
    }

    private var saveTitle: String {
        guard viewModel.hasSeveralExpenses else {
            return String(localized: .voiceConfirmSave)
        }
        return String(localized: .voiceConfirmSaveSeveral(viewModel.heardExpenses.count))
    }

    private func save() {
        Task {
            if await viewModel.onUserDidTapSave() {
                dismiss()
            }
        }
    }
}

#if DEBUG
extension HeardExpense {
    static let previewDinner: HeardExpense = HeardExpense(
        draft: ExpenseDraft(
            title: "Dinner",
            amount: 42.5,
            place: "Sakura Sushi",
            source: .voice
        ),
        datePhrase: "on Tuesday"
    )

    static let previewDinnerWithoutAmount: HeardExpense = HeardExpense(
        draft: ExpenseDraft(
            title: "Dinner",
            place: "Sakura Sushi",
            source: .voice
        ),
        datePhrase: "on Tuesday"
    )

    static let previewLunch: HeardExpense = HeardExpense(
        draft: ExpenseDraft(
            title: "Lunch",
            amount: 12,
            source: .voice
        )
    )

    static let previewGas: HeardExpense = HeardExpense(
        draft: ExpenseDraft(
            title: "Gas",
            amount: 30,
            source: .voice
        )
    )

    static let previewFurnaceWithUnreadDate: HeardExpense = HeardExpense(
        draft: ExpenseDraft(
            title: "Furnace",
            amount: 100,
            place: "Home Depot",
            source: .voice
        ),
        datePhrase: "November 31",
        wasDateRead: false
    )
}

#Preview("Light") {
    PreviewStoreView {
        VoiceViewModelPreviewView(
            step: .confirm,
            heardExpenses: [.previewDinner]
        ) { viewModel in
            HeardExpenseConfirmView(viewModel: viewModel)
        }
    }
}

#Preview("Dark") {
    PreviewStoreView {
        VoiceViewModelPreviewView(
            step: .confirm,
            heardExpenses: [.previewDinner]
        ) { viewModel in
            HeardExpenseConfirmView(viewModel: viewModel)
        }
    }
    .preferredColorScheme(.dark)
}

#Preview("Two expenses, light") {
    PreviewStoreView {
        VoiceViewModelPreviewView(
            step: .confirm,
            transcript: Transcript(
                settledText: "Twelve dollars for lunch and thirty for gas",
                inProgressText: ""
            ),
            heardExpenses: [.previewLunch, .previewGas]
        ) { viewModel in
            HeardExpenseConfirmView(viewModel: viewModel)
        }
    }
}

#Preview("Two expenses, dark") {
    PreviewStoreView {
        VoiceViewModelPreviewView(
            step: .confirm,
            transcript: Transcript(
                settledText: "Twelve dollars for lunch and thirty for gas",
                inProgressText: ""
            ),
            heardExpenses: [.previewLunch, .previewGas]
        ) { viewModel in
            HeardExpenseConfirmView(viewModel: viewModel)
        }
    }
    .preferredColorScheme(.dark)
}

#Preview("No amount heard") {
    PreviewStoreView {
        VoiceViewModelPreviewView(
            step: .confirm,
            transcript: Transcript(
                settledText: "Dinner at Sakura Sushi on Tuesday",
                inProgressText: ""
            ),
            heardExpenses: [.previewDinnerWithoutAmount]
        ) { viewModel in
            HeardExpenseConfirmView(viewModel: viewModel)
        }
    }
}

#Preview("Date not read") {
    PreviewStoreView {
        VoiceViewModelPreviewView(
            step: .confirm,
            transcript: Transcript(
                settledText: "Hundred dollars on November 31 for furnace at Home Depot",
                inProgressText: ""
            ),
            heardExpenses: [.previewFurnaceWithUnreadDate]
        ) { viewModel in
            HeardExpenseConfirmView(viewModel: viewModel)
        }
    }
}
#endif
