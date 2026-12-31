#if DEBUG
import MobileDesignSystem
import SaidspendPreviews
import SaidspendRepository
import SaidspendShared
import SwiftUI

// Gives a preview the category form's view model, with an in-memory store behind it. It's
// created in `.task` because creating the store is async.
struct CategoryFormPreviewView<Content: View>: View {
    private let category: ExpenseCategory?
    private let content: (CategoryFormViewModel) -> Content

    @State private var viewModel: CategoryFormViewModel?

    init(
        category: ExpenseCategory? = nil,
        @ViewBuilder content: @escaping (CategoryFormViewModel) -> Content
    ) {
        self.category = category
        self.content = content
    }

    var body: some View {
        Group {
            if let viewModel {
                content(viewModel)
            } else {
                ProgressView()
            }
        }
        .task {
            DesignSystem.registerFonts()
            do {
                viewModel = CategoryFormViewModel(
                    repositories: try await .inMemory(),
                    category: category
                )
            } catch {
                assertionFailure("Couldn't build the preview store: \(error)")
            }
        }
    }
}
#endif
