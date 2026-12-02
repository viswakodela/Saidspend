import MobileDesignSystem
import SwiftUI

// The Home screen itself. It owns the view model, built once from what
// HomeView passes in (see HomeView for why it's split this way).
struct HomeContentView: View {
    @State private var viewModel: HomeViewModel

    init(repositories: Repositories) {
        _viewModel = State(initialValue: HomeViewModel(repositories: repositories))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                SummaryTilesView(viewModel: viewModel)
                    .padding(.top, 18)
                SpendingChartCardView(viewModel: viewModel)
                    .padding(.top, 14)
                RecentExpensesSectionView(viewModel: viewModel)
                    .padding(.top, 18)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background {
            ZStack(alignment: .top) {
                Color.systemBackground
                Rectangle()
                    .fill(.backgroundWash)
                    .frame(height: 340)
            }
            .ignoresSafeArea()
        }
        .safeAreaInset(edge: .bottom) {
            addExpenseBar
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
        }
        .bottomSheet(item: $viewModel.addExpenseSheet) { sheet in
            switch sheet {
            case .manualEntry:
                ManualEntryView()
            case .voice:
                ContentUnavailableView(
                    String(localized: .homeVoiceComingSoon),
                    systemImage: "mic"
                )
            }
        }
        .task(id: viewModel.range) {
            await viewModel.onViewAppear()
            await viewModel.reloadOnChanges()
        }
    }

    @ViewBuilder
    private var addExpenseBar: some View {
        if viewModel.isVoiceAvailable {
            HStack(spacing: 10) {
                GlassIconButton(
                    systemName: "plus",
                    accessibilityLabel: String(localized: .homeAddManually)
                ) {
                    viewModel.onUserDidTapAddManually()
                }
                VoiceEntryBarView {
                    viewModel.onUserDidTapSayExpense()
                }
            }
        } else {
            PrimaryButton(String(localized: .homeAddExpense), systemName: "plus") {
                viewModel.onUserDidTapAddManually()
            }
        }
    }

    private var header: some View {
        let dateRanges: DateRanges = viewModel.dateRanges
        let date: String = dateRanges.now.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
        return VStack(alignment: .leading, spacing: 6) {
            Text(dateRanges.now.formatted(.dateTime.month(.wide)))
                .textStyle(.largeTitle(lineLimit: 1))
                .minimumScaleFactor(0.6)
                .accessibilityAddTraits(.isHeader)
            Text(
                .homeHeaderDate(
                    date,
                    dateRanges.dayOfMonth,
                    dateRanges.daysInMonth
                )
            )
                .textStyle(.caption2(color: .secondaryLabel))
        }
    }
}

#Preview("Sample data") {
    PreviewStoreView {
        NavigationStack {
            HomeView()
        }
    }
}

#Preview("Sample data, dark") {
    PreviewStoreView {
        NavigationStack {
            HomeView()
        }
    }
    .preferredColorScheme(.dark)
}

#Preview("Empty") {
    PreviewStoreView(sampleData: false) {
        NavigationStack {
            HomeView()
        }
    }
}
