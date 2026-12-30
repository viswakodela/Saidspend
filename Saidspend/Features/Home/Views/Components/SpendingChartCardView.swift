import MobileDesignSystem
import SaidspendPreviews
import SwiftUI

// The dark chart card: a chart type switcher (bars, donut or trend), the
// Week / Month / Year picker, and the chosen chart.
struct SpendingChartCardView: View {
    let viewModel: HomeViewModel

    var body: some View {
        CardBase(style: .inverse, cornerRadius: 22) {
            VStack(alignment: .leading, spacing: 10) {
                pickers
                chosenChart
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 14)
        }
    }

    // MARK: - Pieces

    private var pickers: some View {
        HStack {
            Picker(String(localized: .homeChartType), selection: chartTypeSelection) {
                ForEach(ChartType.allCases) { chartType in
                    Image(systemName: chartType.systemImage)
                        .accessibilityLabel(chartType.name)
                        .tag(chartType)
                }
            }
            .pickerStyle(.segmented)
            .fixedSize()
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

    @ViewBuilder
    private var chosenChart: some View {
        switch viewModel.chartType {
        case .bars:
            SpendingBarsChartView(viewModel: viewModel)
        case .donut:
            CategoryDonutChartView(viewModel: viewModel)
        case .trend:
            SpendingTrendChartView(viewModel: viewModel)
        }
    }

    private var chartTypeSelection: Binding<ChartType> {
        Binding(
            get: { viewModel.chartType },
            set: { viewModel.onUserDidSelectChartType($0) }
        )
    }

    private var rangeSelection: Binding<ChartRange> {
        Binding(
            get: { viewModel.range },
            set: { viewModel.onUserDidSelectRange($0) }
        )
    }
}

#if DEBUG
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

#Preview("Donut") {
    PreviewStoreView {
        HomeViewModelPreviewView(chartType: .donut) { viewModel in
            SpendingChartCardView(viewModel: viewModel)
                .padding()
        }
    }
}

#Preview("Trend") {
    PreviewStoreView {
        HomeViewModelPreviewView(chartType: .trend) { viewModel in
            SpendingChartCardView(viewModel: viewModel)
                .padding()
        }
    }
}

#Preview("Empty donut") {
    PreviewStoreView(sampleData: false) {
        HomeViewModelPreviewView(chartType: .donut) { viewModel in
            SpendingChartCardView(viewModel: viewModel)
                .padding()
        }
    }
}
#endif
