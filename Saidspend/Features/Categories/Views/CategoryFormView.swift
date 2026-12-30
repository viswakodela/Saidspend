import MobileDesignSystem
import SaidspendPreviews
import SaidspendRepository
import SaidspendShared
import SwiftUI

// Reads the store and hands it to the content view, which needs it to create its view model.
struct CategoryFormView: View {
    @Environment(Repositories.self) private var repositories

    /// The category to change, or nil to make a new one.
    var category: ExpenseCategory?
    let onUserDidSaveCategory: (ExpenseCategory) -> Void

    var body: some View {
        CategoryFormContentView(
            repositories: repositories,
            category: category,
            onUserDidSaveCategory: onUserDidSaveCategory
        )
    }
}

#if DEBUG
#Preview("Light") {
    PreviewStoreView {
        Color.systemBackground
            .bottomSheet(isPresented: .constant(true), height: .content) {
                CategoryFormView { _ in }
            }
    }
}

#Preview("Edit") {
    PreviewStoreView {
        Color.systemBackground
            .bottomSheet(isPresented: .constant(true), height: .content) {
                CategoryFormView(
                    category: ExpenseCategory(
                        name: "Pets",
                        symbolName: CategorySymbol.pawPrint.systemName,
                        sortOrder: 9
                    )
                ) { _ in }
            }
    }
}

#Preview("Dark") {
    PreviewStoreView {
        Color.systemBackground
            .bottomSheet(isPresented: .constant(true), height: .content) {
                CategoryFormView { _ in }
            }
    }
    .preferredColorScheme(.dark)
}
#endif
