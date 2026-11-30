import MobileDesignSystem
import SwiftUI

struct SummaryTilesView: View {
    let viewModel: HomeViewModel

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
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
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .textStyle(.caption2(color: highlighted ? .onAccent : .secondaryLabel, lineLimit: 1))
            Text(amount.currency(viewModel.currencyCode))
                .textStyle(.subheadline(color: highlighted ? .onAccent : .label, lineLimit: 1))
                .textDesign(.brand)
                .minimumScaleFactor(0.6)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .background {
            if highlighted {
                RoundedRectangle(cornerRadius: 14)
                    .fill(.accentGradient)
            } else {
                RoundedRectangle(cornerRadius: 14)
                    .fill(.secondarySystemBackground)
                    .strokeBorder(.opaqueSeparator, lineWidth: 1)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    PreviewStoreView {
        HomeViewModelPreviewView { viewModel in
            SummaryTilesView(viewModel: viewModel)
                .padding()
        }
    }
}
