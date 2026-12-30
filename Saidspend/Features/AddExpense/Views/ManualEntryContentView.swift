import MobileDesignSystem
import SaidspendPreviews
import SaidspendRepository
import SaidspendShared
import SaidspendSharedUI
import SwiftUI

// The manual entry form from the design canvas, shown in a bottom sheet over Home.
struct ManualEntryContentView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: ManualEntryViewModel

    init(repositories: Repositories) {
        _viewModel = State(initialValue: ManualEntryViewModel(repositories: repositories))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // A repeating expense has more rows than a small iPhone can show at once.
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text(.manualEntryTitle)
                        .textStyle(.headline())
                        .frame(maxWidth: .infinity)
                        .accessibilityAddTraits(.isHeader)
                    amountField
                        .padding(.top, 26)
                    fieldsCard
                        .padding(.top, 24)
                    fieldNotes
                        .padding(.top, 6)
                        .padding(.horizontal, 16)
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
            saveButton
                .padding(.top, 8)
        }
        .blocksDismiss(viewModel.hasChanges) {
            viewModel.onUserDidAttemptDismiss()
        }
        .alert(
            String(localized: .manualEntryDiscardTitle),
            isPresented: $viewModel.isConfirmingDiscard
        ) {
            // Empty because tapping any alert button closes the alert.
            Button(String(localized: CommonStrings.keepEditing), role: .cancel) {}
            Button(String(localized: CommonStrings.discard), role: .destructive) {
                dismiss()
            }
        } message: {
            Text(CommonStrings.enteredTextWontBeSaved)
        }
        .task {
            await viewModel.onViewAppear()
        }
    }

    private var amountField: some View {
        @Bindable var viewModel: ManualEntryViewModel = viewModel
        return VStack(alignment: .leading, spacing: 0) {
            Text(CommonStrings.fieldAmount)
                .textStyle(.footnote(color: .secondaryLabel))
            InputField(
                style: .amount(
                    currencySymbol: viewModel.currencySymbol,
                    placeholder: String(localized: CommonStrings.amountPlaceholder)
                ),
                formatter: AmountInputFormatter(fractionDigits: viewModel.currencyFractionDigits),
                text: $viewModel.amountText
            )
        }
        .padding(.horizontal, 4)
    }

    private var fieldsCard: some View {
        @Bindable var viewModel: ManualEntryViewModel = viewModel
        return ExpenseFieldsCardView(
            draft: $viewModel.draft,
            categories: viewModel.categories,
            makeCategoryFormViewModel: viewModel.makeCategoryFormViewModel,
            onUserDidCreateCategory: viewModel.onUserDidCreateCategory,
            showsRepeat: true
        )
    }

    private var fieldNotes: some View {
        VStack(alignment: .leading, spacing: 4) {
            if viewModel.draft.isInFuture() {
                Text(.manualEntryFutureDate)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(.manualEntryCategoryHint)
        }
        .textStyle(.footnote(color: .secondaryLabel))
    }

    private var saveButton: some View {
        PrimaryButton(String(localized: .manualEntrySave)) {
            save()
        }
        .disabled(!viewModel.canSave)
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
#Preview("Light") {
    PreviewStoreView {
        Color.systemBackground
            .bottomSheet(isPresented: .constant(true)) {
                ManualEntryView()
            }
    }
}

#Preview("Dark") {
    PreviewStoreView {
        Color.systemBackground
            .bottomSheet(isPresented: .constant(true)) {
                ManualEntryView()
            }
    }
    .preferredColorScheme(.dark)
}
#endif
