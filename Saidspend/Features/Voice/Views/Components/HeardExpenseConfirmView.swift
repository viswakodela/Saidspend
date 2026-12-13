import MobileDesignSystem
import SaidspendRepository
import SwiftUI

struct HeardExpenseConfirmView: View {
    @Bindable var viewModel: VoiceViewModel

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            youSaidCard
            header
                .padding(.top, 20)
            // One card for now; how several look is still open (open question 25).
            if let index = viewModel.heardExpenses.indices.first {
                card(for: $viewModel.heardExpenses[index])
            }
            Spacer(minLength: 24)
            buttons
        }
        .task {
            await viewModel.onViewAppear()
        }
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

    private func card(for heardExpense: Binding<HeardExpense>) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            amountField(for: heardExpense)
                .padding(.top, 14)
            ExpenseFieldsCardView(
                draft: heardExpense.draft,
                categories: viewModel.categories
            )
            .padding(.top, 16)
            if let datePhrase = heardExpense.wrappedValue.datePhrase {
                dateNote(
                    datePhrase: datePhrase,
                    wasDateRead: heardExpense.wrappedValue.date != nil
                )
            }
        }
    }

    // Says where the date came from, or, when the words couldn't be read, that today is only
    // a placeholder to check.
    private func dateNote(
        datePhrase: String,
        wasDateRead: Bool
    ) -> some View {
        Group {
            if wasDateRead {
                Text(.voiceConfirmDateFrom(datePhrase))
                    .textStyle(.footnote(color: .secondaryLabel))
            } else {
                Text(.voiceConfirmDateNotRead(datePhrase))
                    .textStyle(.footnote())
            }
        }
        .padding(.top, 6)
        .padding(.horizontal, 16)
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
                    placeholder: String(localized: .manualEntryAmountPlaceholder),
                    isHighlighted: !wasAmountHeard
                ),
                formatter: AmountInputFormatter(fractionDigits: draft.currencyFractionDigits),
                text: heardExpense.amountText
            )
            if !wasAmountHeard {
                Text(.voiceConfirmAmountMissingHint)
                    .textStyle(.footnote())
            }
        }
        .padding(.horizontal, 4)
    }

    private var buttons: some View {
        HStack(spacing: 10) {
            GlassButton(String(localized: .voiceConfirmDiscard), size: .large) {
                dismiss()
            }
            PrimaryButton(String(localized: .voiceConfirmSave)) {
                save()
            }
            .disabled(!viewModel.canSave)
        }
        .padding(.bottom, 8)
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
#endif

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
