import MobileDesignSystem
import SaidspendRepository
import SaidspendShared
import SwiftUI

// Loads the expense, then shows it. The title, background and Delete button are here, so they're
// in place from the first frame. Goes back when there's no expense to show.
struct ExpenseDetailLoadingView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: ExpenseDetailLoadingViewModel

    init(
        expenseID: Expense.ID,
        repositories: Repositories,
        deletion: ExpenseDeletionState
    ) {
        _viewModel = State(
            initialValue: ExpenseDetailLoadingViewModel(
                expenseID: expenseID,
                repositories: repositories,
                deletion: deletion
            )
        )
    }

    var body: some View {
        ZStack {
            // Behind the keyboard too, or white shows at its round corners.
            Color.systemBackground
                .ignoresSafeArea()
            if let detail = viewModel.detail {
                ExpenseDetailContentView(viewModel: detail)
            }
        }
        .navigationTitle(String(localized: .expenseDetailTitle))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                deleteButton
            }
        }
        .onChange(of: viewModel.shouldDismiss) {
            dismiss()
        }
        .task {
            await viewModel.onViewAppear()
        }
    }

    // MARK: - Pieces

    private var deleteButton: some View {
        Button(
            String(localized: .expenseDetailDelete),
            systemImage: "trash"
        ) {
            delete()
        }
        .tint(Color.systemRed)
        // Not disabled for the moment it loads: it would stay grey until the screen has slid in.
        .disabled(viewModel.detail?.canDelete == false)
    }

    private func delete() {
        Task {
            await viewModel.detail?.onUserDidTapDelete()
        }
    }
}
