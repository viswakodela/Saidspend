import MobileDesignSystem
import SaidspendPreviews
import SaidspendShared
import SwiftUI

struct SummaryTilesView: View {
    let viewModel: HomeViewModel

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout: AnyLayout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 8))
            : AnyLayout(HStackLayout(spacing: 8))
        layout {
            tile(
                String(localized: .homeTileToday),
                amount: viewModel.todayTotal
            )
            tile(
                String(localized: .homeTileThisWeek),
                amount: viewModel.weekTotal
            )
            tile(
                String(localized: .homeTileMonth),
                amount: viewModel.monthTotal,
                highlighted: true
            )
        }
    }

    private func tile(
        _ title: String,
        amount: Decimal,
        highlighted: Bool = false
    ) -> some View {
        SummaryTile(
            title: title,
            value: amount.currency(viewModel.currencyCode),
            style: highlighted ? .accent : .standard
        )
    }
}

#if DEBUG
#Preview {
    PreviewStoreView {
        HomeViewModelPreviewView { viewModel in
            SummaryTilesView(viewModel: viewModel)
                .padding()
        }
    }
}
#endif
