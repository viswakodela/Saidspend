#if DEBUG
import SaidspendPreviews
import SaidspendRepository
import SaidspendShared
import SwiftUI

// Builds a HomeViewModel on the preview store and runs its onViewAppear, for
// previews of Home's parts. Use inside PreviewStoreView.
struct HomeViewModelPreviewView<Content: View>: View {
    var range: ChartRange = .month
    var chartType: ChartType = .bars
    @ViewBuilder var content: (HomeViewModel) -> Content

    @Environment(Repositories.self) private var repositories
    @State private var viewModel: HomeViewModel?

    var body: some View {
        Group {
            if let viewModel {
                content(viewModel)
            } else {
                ProgressView()
            }
        }
        .task {
            let viewModel: HomeViewModel = HomeViewModel(
                repositories: repositories,
                deletion: ExpenseDeletionState(expenses: repositories.expenses),
                defaults: UserDefaults(suiteName: "preview") ?? .standard
            )
            viewModel.onUserDidSelectRange(range)
            viewModel.onUserDidSelectChartType(chartType)
            self.viewModel = viewModel
        }
        .task(id: viewModel?.range) {
            await viewModel?.onViewAppear()
        }
    }
}
#endif
