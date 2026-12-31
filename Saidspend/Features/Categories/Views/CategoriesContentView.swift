import MobileDesignSystem
import SaidspendRepository
import SaidspendShared
import SaidspendSharedUI
import SwiftUI

struct CategoriesContentView: View {
    @State private var viewModel: CategoriesViewModel
    // Symbols differ in width, so each gets the same space and the names line up.
    @ScaledMetric(relativeTo: .body) private var symbolWidth: CGFloat = 24

    init(repositories: Repositories) {
        _viewModel = State(initialValue: CategoriesViewModel(repositories: repositories))
    }

    var body: some View {
        List {
            if viewModel.hasLoaded {
                Group {
                    builtInSection
                    yoursSection
                }
                .listRowBackground(Color.secondarySystemGroupedBackground)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .softTopScrollEdge()
        .background(Color.systemBackground)
        .navigationTitle(String(localized: .categoriesTitle))
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(viewModel.dateRanges.now, format: .dateTime.month(.wide))
                    .textStyle(.headline())
            }
        }
        .toolbar(.hidden, for: .tabBar)
        // A new or changed category shows up by itself, because the list reloads when the store changes.
        .bottomSheet(isPresented: $viewModel.isCreatingCategory, height: .content) {
            CategoryFormView(viewModel: viewModel.makeCategoryFormViewModel()) { _ in }
        }
        .bottomSheet(item: $viewModel.categoryToEdit, height: .content) { category in
            CategoryFormView(viewModel: viewModel.makeCategoryFormViewModel(editing: category)) { _ in }
        }
        .alert(
            String(localized: .categoriesDeleteTitle(viewModel.deletion?.category.name ?? "")),
            isPresented: $viewModel.isConfirmingDelete,
            presenting: viewModel.deletion
        ) { deletion in
            // Empty because tapping any alert button closes the alert.
            Button(String(localized: .categoriesDeleteCancel), role: .cancel) {}
            Button(String(localized: .categoriesDelete), role: .destructive) {
                Task {
                    await viewModel.onUserDidConfirmDelete(deletion)
                }
            }
        } message: { deletion in
            if deletion.expenseCount > 0 {
                Text(.categoriesDeleteMessage(deletion.expenseCount))
            } else {
                Text(.categoriesDeleteMessageEmpty)
            }
        }
        // With no buttons of its own, an alert shows OK.
        .alert(
            String(localized: .categoriesDeleteErrorTitle),
            isPresented: $viewModel.isShowingDeleteError
        ) {} message: {
            Text(CommonStrings.pleaseTryAgain)
        }
        .task {
            await viewModel.onViewAppear()
            await viewModel.reloadOnChanges()
        }
    }

    // MARK: - Pieces

    private var builtInSection: some View {
        Section {
            ForEach(viewModel.builtIn, id: \.category.id) { categoryTotal in
                row(for: categoryTotal)
            }
        } header: {
            header(.categoriesBuiltIn)
        }
    }

    private var yoursSection: some View {
        Section {
            ForEach(viewModel.yours, id: \.category.id) { categoryTotal in
                yoursRow(for: categoryTotal)
            }
            newCategoryButton
        } header: {
            header(.categoriesYours)
        } footer: {
            if !yoursNotes.isEmpty {
                Text(yoursNotes.joined(separator: " "))
                    .textStyle(.footnote(color: .secondaryLabel))
            }
        }
    }

    private var yoursNotes: [String] {
        var notes: [String] = []
        if viewModel.showsModelNote {
            notes.append(String(localized: .categoriesModelNote))
        }
        if !viewModel.yours.isEmpty {
            notes.append(String(localized: .categoriesSwipeNote))
        }
        return notes
    }

    private var newCategoryButton: some View {
        Button {
            viewModel.onUserDidTapNewCategory()
        } label: {
            label(String(localized: CommonStrings.newCategory), systemName: "plus")
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
        }
    }

    // A category of your own opens when it's tapped. The built-in ones can't be changed.
    private func yoursRow(for categoryTotal: CategoryTotal) -> some View {
        Button {
            viewModel.onUserDidTapCategory(categoryTotal.category)
        } label: {
            HStack(spacing: 8) {
                row(for: categoryTotal)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .textStyle(.footnote(color: .tertiaryLabel))
                    .accessibilityHidden(true)
            }
            .contentShape(.rect)
        }
        .swipeActions(edge: .trailing) {
            // Not a destructive button: a List takes the row away for one, before the alert's answer.
            Button(String(localized: .categoriesDelete)) {
                Task {
                    await viewModel.onUserDidTapDelete(categoryTotal.category)
                }
            }
            .tint(Color.systemRed)
        }
    }

    private func row(for categoryTotal: CategoryTotal) -> some View {
        LabeledContent {
            Text(categoryTotal.total.currency(viewModel.currencyCode))
                .textStyle(.body(color: .secondaryLabel))
                .monospacedDigit()
        } label: {
            label(categoryTotal.category.name, systemName: categoryTotal.category.symbolName)
        }
        .accessibilityElement(children: .combine)
    }

    private func label(
        _ title: String,
        systemName: String
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: systemName)
                .textStyle(.body(color: .label))
                .frame(width: symbolWidth)
                .accessibilityHidden(true)
            Text(title)
                .textStyle(.body(color: .label))
        }
        // The line between rows starts under the symbol, not under the name.
        .alignmentGuide(.listRowSeparatorLeading) { dimensions in
            dimensions[.leading]
        }
    }

    private func header(_ title: LocalizedStringResource) -> some View {
        Text(title)
            .textCase(nil)
            .textStyle(.footnote(color: .secondaryLabel))
    }
}
