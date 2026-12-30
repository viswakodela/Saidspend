import MobileDesignSystem
import SaidspendRepository
import SaidspendShared
import SwiftUI

// A name and a symbol for a category of your own, in a bottom sheet. It makes a new
// one, or changes one you have.
struct CategoryFormContentView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var viewModel: CategoryFormViewModel
    @State private var hasTappedName: Bool = false
    @FocusState private var isNameFocused: Bool

    private let onUserDidSaveCategory: (ExpenseCategory) -> Void

    init(
        repositories: Repositories,
        category: ExpenseCategory?,
        onUserDidSaveCategory: @escaping (ExpenseCategory) -> Void
    ) {
        _viewModel = State(initialValue: CategoryFormViewModel(repositories: repositories, category: category))
        self.onUserDidSaveCategory = onUserDidSaveCategory
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text(viewModel.isEditing ? .editCategoryTitle : .newCategoryTitle)
                        .textStyle(.headline())
                        .frame(maxWidth: .infinity)
                        .accessibilityAddTraits(.isHeader)
                    nameField
                        .padding(.top, 22)
                    nameNote
                        .padding(.top, 8)
                        .padding(.horizontal, 16)
                    symbols
                        .padding(.top, 20)
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            saveButton
                .padding(.top, 16)
        }
        // Full height once typing starts, so the button stays above the keyboard and the symbols
        // scroll. It stays that way: shrinking while the keyboard closes squeezes the symbols.
        .fillsBottomSheet(hasTappedName || dynamicTypeSize.isAccessibilitySize)
        .onChange(of: isNameFocused) {
            hasTappedName = true
        }
        .blocksDismiss(viewModel.hasChanges) {
            viewModel.onUserDidAttemptDismiss()
        }
        .alert(
            String(localized: viewModel.isEditing ? CommonStrings.expenseDetailDiscardTitle : .newCategoryDiscardTitle),
            isPresented: $viewModel.isConfirmingDiscard
        ) {
            // Empty because tapping any alert button closes the alert.
            Button(String(localized: CommonStrings.manualEntryKeepEditing), role: .cancel) {}
            Button(String(localized: CommonStrings.manualEntryDiscard), role: .destructive) {
                dismiss()
            }
        } message: {
            Text(viewModel.isEditing ? CommonStrings.expenseDetailDiscardMessage : CommonStrings.manualEntryDiscardMessage)
        }
        // With no buttons of its own, an alert shows OK.
        .alert(
            String(localized: viewModel.isEditing ? CommonStrings.expenseDetailSaveErrorTitle : .newCategorySaveErrorTitle),
            isPresented: $viewModel.isShowingSaveError
        ) {} message: {
            Text(CommonStrings.expenseDetailSaveErrorMessage)
        }
        .task {
            await viewModel.onViewAppear()
        }
    }

    // MARK: - Pieces

    private var nameField: some View {
        HStack(spacing: 12) {
            IconTile(systemName: viewModel.symbol.systemName, style: .large)
            InputField(
                style: .card(placeholder: String(localized: .newCategoryName)),
                formatter: MaximumLengthFormatter(CategoryName.maximumLength),
                text: $viewModel.name
            )
            .focused($isNameFocused)
            .submitLabel(.done)
        }
    }

    @ViewBuilder
    private var nameNote: some View {
        if let nameError = viewModel.nameError {
            FieldError(nameError)
        } else {
            Text(.newCategoryNameHint)
                .textStyle(.footnote(color: .secondaryLabel))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var symbols: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(.newCategorySymbol)
                .textStyle(.caption2(color: .secondaryLabel))
                .padding(.horizontal, 4)
                .accessibilityAddTraits(.isHeader)
            SymbolGrid(
                items: CategorySymbol.allCases.map { symbol in
                    SymbolGrid.Item(systemName: symbol.systemName, accessibilityLabel: symbol.name)
                },
                selectedSystemName: viewModel.symbol.systemName
            ) { systemName in
                viewModel.onUserDidSelectSymbol(systemName)
            }
        }
    }

    private var saveButton: some View {
        PrimaryButton(String(localized: viewModel.isEditing ? .editCategorySave : .newCategoryCreate)) {
            save()
        }
        .disabled(!viewModel.canSave)
        .padding(.bottom, 8)
    }

    private func save() {
        Task {
            if let category = await viewModel.onUserDidTapSave() {
                onUserDidSaveCategory(category)
                dismiss()
            }
        }
    }
}
