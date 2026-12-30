import SaidspendPreviews
import SaidspendRepository
import SwiftUI

// Reads the store and hands it to the content view, which needs it to create its view model.
struct CategoriesView: View {
    @Environment(Repositories.self) private var repositories

    var body: some View {
        CategoriesContentView(repositories: repositories)
    }
}

#if DEBUG
#Preview("Light") {
    PreviewStoreView {
        NavigationStack {
            CategoriesView()
        }
    }
}

#Preview("Dark") {
    PreviewStoreView {
        NavigationStack {
            CategoriesView()
        }
    }
    .preferredColorScheme(.dark)
}

#Preview("Nothing spent") {
    PreviewStoreView(sampleData: false) {
        NavigationStack {
            CategoriesView()
        }
    }
}
#endif
