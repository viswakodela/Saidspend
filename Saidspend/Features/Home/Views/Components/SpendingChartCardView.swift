import MobileDesignSystem
import SwiftUI

// The dark chart card. Only the daily bars chart exists so far; the donut and
// trend charts, and the switcher between them, come next.
struct SpendingChartCardView: View {
    let viewModel: HomeViewModel

    var body: some View {
        CardBase(style: .inverse, cornerRadius: 22) {
            VStack(alignment: .leading, spacing: 10) {
                rangePicker
                SpendingBarsChartView(viewModel: viewModel)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 14)
        }
    }

    // MARK: - Pieces

    private var rangePicker: some View {
        HStack {
            Spacer()
            Picker(String(localized: .homeChartRange), selection: rangeSelection) {
                ForEach(ChartRange.allCases) { range in
                    Text(range.shortName)
                        .accessibilityLabel(range.name)
                        .tag(range)
                }
            }
            .pickerStyle(.segmented)
            .fixedSize()
        }
    }

    private var rangeSelection: Binding<ChartRange> {
        Binding(
            get: { viewModel.range },
            set: { viewModel.onUserDidSelectRange($0) }
        )
    }
}

#Preview {
    PreviewStoreView {
        HomeViewModelPreviewView { viewModel in
            SpendingChartCardView(viewModel: viewModel)
                .padding()
        }
    }
}

#Preview("Year") {
    PreviewStoreView {
        HomeViewModelPreviewView(range: .year) { viewModel in
            SpendingChartCardView(viewModel: viewModel)
                .padding()
        }
    }
}
