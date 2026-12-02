import MobileDesignSystem
import SaidspendRepository
import SwiftUI

// The manual entry form from the design canvas, shown in a bottom sheet over Home.
struct ManualEntryContentView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: ManualEntryViewModel
    @State private var isConfirmingDiscard: Bool = false

    init(repositories: Repositories) {
        _viewModel = State(initialValue: ManualEntryViewModel(repositories: repositories))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(.manualEntryTitle)
                .textStyle(.headline())
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.isHeader)
            amountField
                .padding(.top, 26)
            fieldsCard
                .padding(.top, 24)
            Text(.manualEntryCategoryHint)
                .textStyle(.footnote(color: .secondaryLabel))
                .padding(.top, 6)
                .padding(.horizontal, 16)
            Spacer(minLength: 24)
            saveButton
        }
        .blocksDismiss(viewModel.hasChanges) {
            isConfirmingDiscard = true
        }
        .alert(
            String(localized: .manualEntryDiscardTitle),
            isPresented: $isConfirmingDiscard
        ) {
            Button(String(localized: .manualEntryKeepEditing), role: .cancel) {}
            Button(String(localized: .manualEntryDiscard), role: .destructive) {
                dismiss()
            }
        } message: {
            Text(.manualEntryDiscardMessage)
        }
        .task {
            await viewModel.onViewAppear()
        }
    }

    private var amountField: some View {
        @Bindable var viewModel: ManualEntryViewModel = viewModel
        return VStack(alignment: .leading, spacing: 0) {
            Text(.manualEntryAmount)
                .textStyle(.footnote(color: .secondaryLabel))
            InputField(
                style: .amount(
                    currencySymbol: viewModel.currencySymbol,
                    placeholder: String(localized: .manualEntryAmountPlaceholder)
                ),
                formatter: AmountInputFormatter(fractionDigits: viewModel.currencyFractionDigits),
                text: $viewModel.amountText
            )
        }
        .padding(.horizontal, 4)
    }

    private var fieldsCard: some View {
        @Bindable var viewModel: ManualEntryViewModel = viewModel
        return VStack(spacing: 0) {
            row(divider: true) {
                InputField(
                    style: .row(
                        label: String(localized: .manualEntryWhat),
                        placeholder: String(localized: .manualEntryRequired)
                    ),
                    text: $viewModel.draft.title
                )
            }
            row(divider: true) {
                InputField(
                    style: .row(
                        label: String(localized: .manualEntryWhere),
                        placeholder: String(localized: .manualEntryOptional)
                    ),
                    text: $viewModel.draft.place
                )
            }
            row(divider: true) {
                Text(.manualEntryCategory)
                Spacer()
                Picker(String(localized: .manualEntryCategory), selection: $viewModel.draft.categoryID) {
                    ForEach(viewModel.categories) { category in
                        Text(verbatim: category.name)
                            .tag(Optional(category.id))
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .tint(.secondaryLabel)
            }
            row(divider: true) {
                DatePicker(
                    String(localized: .manualEntryDate),
                    selection: $viewModel.draft.date,
                    displayedComponents: .date
                )
                .datePickerStyle(.compact)
            }
            row(divider: false) {
                InputField(
                    style: .row(
                        label: String(localized: .manualEntryNotes),
                        placeholder: String(localized: .manualEntryOptional)
                    ),
                    text: $viewModel.draft.notes
                )
            }
        }
        .textStyle(.body())
        .background(.secondarySystemGroupedBackground, in: .rect(cornerRadius: 26))
    }

    private func row<Content: View>(
        divider: Bool,
        @ViewBuilder content: () -> Content
    ) -> some View {
        HStack(spacing: 12) {
            content()
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, minHeight: 52)
        .overlay(alignment: .bottom) {
            if divider {
                Rectangle()
                    .fill(.separator)
                    .frame(height: 1)
                    .padding(.leading, 16)
            }
        }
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
