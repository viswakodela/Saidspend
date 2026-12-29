import MobileDesignSystem
import SaidspendRepository
import SwiftUI

// Reads the store and hands it to the content view, which needs it to create its view model.
struct CategoryFormView: View {
    @Environment(Repositories.self) private var repositories

    let onUserDidCreateCategory: (ExpenseCategory) -> Void

    var body: some View {
        CategoryFormContentView(
            repositories: repositories,
            onUserDidCreateCategory: onUserDidCreateCategory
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
