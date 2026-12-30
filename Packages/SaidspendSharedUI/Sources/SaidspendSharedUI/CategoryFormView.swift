import MobileDesignSystem
import SaidspendRepository
import SaidspendShared
import SwiftUI

// The category form for a bottom sheet. The screen that opens it creates its view model.
public struct CategoryFormView: View {
    private let viewModel: CategoryFormViewModel
    private let onUserDidSaveCategory: (ExpenseCategory) -> Void

    public init(
        viewModel: CategoryFormViewModel,
        onUserDidSaveCategory: @escaping (ExpenseCategory) -> Void
    ) {
        self.viewModel = viewModel
        self.onUserDidSaveCategory = onUserDidSaveCategory
    }

    public var body: some View {
        CategoryFormContentView(
            viewModel: viewModel,
            onUserDidSaveCategory: onUserDidSaveCategory
        )
    }
}

#if DEBUG
#Preview("Light") {
    CategoryFormPreviewView { viewModel in
        Color.systemBackground
            .bottomSheet(isPresented: .constant(true), height: .content) {
                CategoryFormView(viewModel: viewModel) { _ in }
            }
    }
}

#Preview("Edit") {
    CategoryFormPreviewView(
        category: ExpenseCategory(
            name: "Pets",
            symbolName: CategorySymbol.pawPrint.systemName,
            sortOrder: 9
        )
    ) { viewModel in
        Color.systemBackground
            .bottomSheet(isPresented: .constant(true), height: .content) {
                CategoryFormView(viewModel: viewModel) { _ in }
            }
    }
}

#Preview("Dark") {
    CategoryFormPreviewView { viewModel in
        Color.systemBackground
            .bottomSheet(isPresented: .constant(true), height: .content) {
                CategoryFormView(viewModel: viewModel) { _ in }
            }
    }
    .preferredColorScheme(.dark)
}
#endif
