import MobileDesignSystem
import SwiftUI

// The Home screen itself. It owns the view model, built once from what
// HomeView passes in (see HomeView for why it's split this way).
struct HomeContentView: View {
    @Environment(Router.self) private var router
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
                if !viewModel.upcoming.isEmpty {
                    UpcomingExpensesSectionView(viewModel: viewModel)
                        .padding(.top, 18)
                }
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
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(String(localized: .homeAllExpenses), systemImage: "list.bullet") {
                    router.path.append(HomeRoute.allExpenses)
                }
                .tint(Color.label)
            }
        }
        .safeAreaInset(edge: .bottom) {
            addExpenseBar
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
        }
        .bottomSheet(
            item: $viewModel.addExpenseSheet,
            height: sheetHeight
        ) { sheet in
            switch sheet {
            case .manualEntry:
                ManualEntryView()
            case .voice:
                VoiceView {
                    viewModel.onUserDidTapTypeInstead()
                }
            case .voiceNotReady:
                VoiceView(step: .error(.notReady)) {
                    viewModel.onUserDidTapTypeInstead()
                }
            }
        }
        .task(id: viewModel.range) {
            await viewModel.onViewAppear()
            await viewModel.reloadOnChanges()
        }
    }

    // Voice starts small while listening and grows to fit each step.
    private func sheetHeight(for sheet: AddExpenseSheet) -> BottomSheetHeight {
        switch sheet {
        case .manualEntry:
            .full
        case .voice, .voiceNotReady:
            .content
        }
    }

    @ViewBuilder
    private var addExpenseBar: some View {
        switch viewModel.voiceAvailability {
        case .available, .notReady:
            HStack(spacing: 10) {
                GlassIconButton(
                    systemName: "plus",
                    accessibilityLabel: String(localized: .homeAddManually)
                ) {
                    viewModel.onUserDidTapAddManually()
                }
                VoiceEntryBarView(isReady: viewModel.voiceAvailability == .available) {
                    viewModel.onUserDidTapSayExpense()
                }
            }
        case .unavailable:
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

#if DEBUG
#Preview("Sample data") {
    PreviewStoreView {
        HomeTabView(router: Router())
    }
}

#Preview("Sample data, dark") {
    PreviewStoreView {
        HomeTabView(router: Router())
    }
    .preferredColorScheme(.dark)
}

#Preview("Empty") {
    PreviewStoreView(sampleData: false) {
        HomeTabView(router: Router())
    }
}
#endif
