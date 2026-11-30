import MobileDesignSystem
import SaidspendRepository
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
        .task {
            await viewModel.onViewAppear()
        }
    }

    private var amountField: some View {
        @Bindable var viewModel: ManualEntryViewModel = viewModel
        return VStack(alignment: .leading, spacing: 0) {
            Text(.manualEntryAmount)
                .textStyle(.footnote(color: .secondaryLabel))
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(verbatim: viewModel.currencySymbol)
                    .textStyle(.largeTitle(color: .secondaryLabel))
                TextField(
                    String(localized: .manualEntryAmountPlaceholder),
                    value: $viewModel.draft.amount,
                    format: .number.precision(.fractionLength(0...2))
                )
                .keyboardType(.decimalPad)
                .textStyle(.extraLargeTitle())
            }
            .padding(.bottom, 6)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(.label)
                    .frame(height: 2)
            }
        }
        .padding(.horizontal, 4)
    }

    private var fieldsCard: some View {
        @Bindable var viewModel: ManualEntryViewModel = viewModel
        return VStack(spacing: 0) {
            row(divider: true) {
                Text(.manualEntryWhat)
                TextField(String(localized: .manualEntryWhat), text: $viewModel.draft.title)
                    .multilineTextAlignment(.trailing)
            }
            row(divider: true) {
                Text(.manualEntryWhere)
                TextField(String(localized: .manualEntryWhere), text: $viewModel.draft.place)
                    .multilineTextAlignment(.trailing)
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
                Text(.manualEntryNotes)
                TextField(String(localized: .manualEntryNotesPlaceholder), text: $viewModel.draft.notes)
                    .multilineTextAlignment(.trailing)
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
        Button {
            Task {
                if await viewModel.save() {
                    dismiss()
                }
            }
        } label: {
            Text(.manualEntrySave)
                .textStyle(.headline(color: .onPrimaryButton))
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(.primaryButton, in: .capsule)
        }
        .buttonStyle(.plain)
        .disabled(!viewModel.canSave)
        .opacity(viewModel.canSave ? 1 : 0.4)
        .padding(.bottom, 8)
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
