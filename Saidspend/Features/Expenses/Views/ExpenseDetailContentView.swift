import MobileDesignSystem
import SaidspendRepository
import SaidspendShared
import SaidspendSharedUI
import SwiftUI

// One saved expense. Every field can be changed in place.
struct ExpenseDetailContentView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: ExpenseDetailViewModel

    init(
        repositories: Repositories,
        expense: Expense,
        deletion: ExpenseDeletionState
    ) {
        _viewModel = State(
            initialValue: ExpenseDetailViewModel(
                repositories: repositories,
                expense: expense,
                deletion: deletion
            )
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                    .padding(.horizontal, 4)
                fieldsCard
                    .padding(.top, 20)
                if viewModel.draft.isInFuture() {
                    Text(.manualEntryFutureDate)
                        .textStyle(.footnote(color: .secondaryLabel))
                        .padding(.top, 6)
                        .padding(.horizontal, 16)
                }
                if let nextDateMessage = viewModel.nextDateMessage {
                    Text(verbatim: nextDateMessage)
                        .textStyle(.footnote(color: .secondaryLabel))
                        .padding(.top, 6)
                        .padding(.horizontal, 16)
                }
                added
                    .padding(.top, 14)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .scrollDismissesKeyboard(.interactively)
        // Pinned to the bottom, so it moves up with the keyboard and is never covered.
        .safeAreaInset(edge: .bottom) {
            saveButton
        }
        // Behind the keyboard too, or white shows at its round corners.
        .background {
            Color.systemBackground
                .ignoresSafeArea()
        }
        .navigationTitle(String(localized: .expenseDetailTitle))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        // The system back button and swipe can't ask first, so they're replaced only while
        // there's something to lose.
        .navigationBarBackButtonHidden(viewModel.hasChanges)
        .toolbar {
            if viewModel.hasChanges {
                ToolbarItem(placement: .topBarLeading) {
                    backButton
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                deleteButton
            }
        }
        .alert(
            String(localized: CommonStrings.expenseDetailDiscardTitle),
            isPresented: $viewModel.isConfirmingDiscard
        ) {
            // Empty because tapping any alert button closes the alert.
            Button(String(localized: CommonStrings.manualEntryKeepEditing), role: .cancel) {}
            Button(String(localized: CommonStrings.manualEntryDiscard), role: .destructive) {
                dismiss()
            }
        } message: {
            Text(CommonStrings.expenseDetailDiscardMessage)
        }
        .repeatingExpenseAlert(
            String(localized: .repeatingChangeTitle),
            message: viewModel.changeMessage,
            isPresented: $viewModel.isAskingWhichToChange,
            onlyThisOne: saveOnlyThisOne,
            thisAndLater: saveThisAndLater
        )
        .alert(
            String(localized: .repeatingChangeTitle),
            isPresented: $viewModel.isConfirmingSchedule
        ) {
            Button(String(localized: CommonStrings.repeatingCancel), role: .cancel) {}
            Button(String(localized: .repeatingChange)) {
                saveThisAndLater()
            }
        } message: {
            Text(verbatim: viewModel.scheduleMessage)
        }
        .alert(
            String(localized: .repeatingStopTitle(viewModel.expense.displayName)),
            isPresented: $viewModel.isConfirmingStop
        ) {
            Button(String(localized: CommonStrings.repeatingCancel), role: .cancel) {}
            Button(String(localized: .repeatingStop), role: .destructive) {
                saveThisAndLater()
            }
        } message: {
            Text(.repeatingStopMessage)
        }
        .repeatingExpenseAlert(
            String(localized: CommonStrings.repeatingDeleteTitle),
            message: viewModel.repeatsMessage,
            role: .destructive,
            isPresented: $viewModel.isAskingWhichToDelete,
            onlyThisOne: deleteOnlyThisOne,
            thisAndLater: deleteThisAndLater
        )
        // With no buttons of its own, an alert shows OK.
        .alert(
            String(localized: CommonStrings.expenseDetailSaveErrorTitle),
            isPresented: $viewModel.isShowingSaveError
        ) {} message: {
            Text(CommonStrings.expenseDetailSaveErrorMessage)
        }
        .onChange(of: viewModel.shouldDismiss) {
            dismiss()
        }
        .task {
            await viewModel.onViewAppear()
        }
    }

    // MARK: - Pieces

    // The name, category and amount change as the fields do.
    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                IconTile(systemName: viewModel.category.symbolName, style: .large)
                VStack(alignment: .leading, spacing: 6) {
                    Text(verbatim: name)
                        .textStyle(.title2(lineLimit: 2))
                        .accessibilityAddTraits(.isHeader)
                    AccentTag(viewModel.category.name, isCapsule: true)
                }
            }
            Text(CommonStrings.expenseAmountSpent((viewModel.draft.amount ?? 0).currency(viewModel.draft.currencyCode)))
                .textStyle(.extraLargeTitle(lineLimit: 1))
                .minimumScaleFactor(0.5)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // The category stands in while What is empty, so the heading keeps its height.
    private var name: String {
        viewModel.draft.title.isEmpty ? viewModel.category.name : viewModel.draft.title
    }

    private var fieldsCard: some View {
        ExpenseFieldsCardView(
            draft: $viewModel.draft,
            categories: viewModel.categories,
            onUserDidCreateCategory: viewModel.onUserDidCreateCategory,
            amountText: $viewModel.amountText,
            showsRepeat: viewModel.showsRepeat
        )
    }

    @ViewBuilder
    private var added: some View {
        if let spokenText = viewModel.expense.spokenText {
            CardBase(style: .dashed, cornerRadius: 18) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(.expenseDetailAddedByVoice(addedDate, addedTime))
                        .textStyle(.caption2(color: .secondaryLabel))
                    Text(.voiceConfirmQuote(spokenText))
                        .textStyle(.footnote())
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 12)
                .padding(.horizontal, 16)
            }
        } else {
            Text(.expenseDetailAdded(addedDate))
                .textStyle(.caption2(color: .secondaryLabel))
                .padding(.horizontal, 16)
        }
    }

    private var addedDate: String {
        DateRanges().monthAndDay(for: viewModel.expense.createdAt)
    }

    private var addedTime: String {
        viewModel.expense.createdAt.formatted(date: .omitted, time: .shortened)
    }

    private var backButton: some View {
        Button(
            String(localized: .expenseDetailBack),
            systemImage: "chevron.backward"
        ) {
            viewModel.onUserDidTapBack()
        }
        .tint(Color.label)
    }

    private var deleteButton: some View {
        Button(
            String(localized: .expenseDetailDelete),
            systemImage: "trash"
        ) {
            delete()
        }
        .tint(Color.systemRed)
        .disabled(!viewModel.canDelete)
    }

    private var saveButton: some View {
        PrimaryButton(String(localized: .expenseDetailSave)) {
            save()
        }
        .disabled(!viewModel.canSave)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private func delete() {
        Task {
            await viewModel.onUserDidTapDelete()
        }
    }

    private func deleteOnlyThisOne() {
        Task {
            await viewModel.onUserDidDeleteOnlyThisOne()
        }
    }

    private func deleteThisAndLater() {
        Task {
            await viewModel.onUserDidDeleteThisAndLater()
        }
    }

    private func save() {
        Task {
            await viewModel.onUserDidTapSave()
        }
    }

    private func saveOnlyThisOne() {
        Task {
            await viewModel.onUserDidSaveOnlyThisOne()
        }
    }

    private func saveThisAndLater() {
        Task {
            await viewModel.onUserDidSaveThisAndLater()
        }
    }
}
