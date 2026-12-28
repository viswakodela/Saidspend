import MobileDesignSystem
import SaidspendRepository
import SwiftUI

// The Home screen itself. It owns the view model, built once from what
// HomeView passes in (see HomeView for why it's split this way).
struct HomeContentView: View {
    @Environment(Router.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.screenBottomSafeArea) private var screenBottomSafeArea
    @State private var viewModel: HomeViewModel
    @State private var bottomSafeArea: CGFloat = 0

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
                    UpcomingExpensesSectionView(viewModel: viewModel, onUserDidTapExpense: open)
                        .padding(.top, 18)
                }
                RecentExpensesSectionView(viewModel: viewModel, onUserDidTapExpense: open)
                    .padding(.top, 18)
                if viewModel.showsSeeAllExpenses {
                    DisclosureButton(String(localized: .homeSeeAllExpenses)) {
                        viewModel.onUserDidTapSeeAllExpenses()
                        router.path.append(HomeRoute.allExpenses)
                    }
                    .padding(.top, 4)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
            // Animates changes such as a deleted row closing up. The first load just appears.
            .animation(.default, value: viewModel.listUpdateCount)
        }
        .swipeToDeleteContainer()
        .onScrollDistanceChange { distance in
            viewModel.onUserDidScroll(to: distance)
        }
        .softTopScrollEdge()
        .background {
            ZStack(alignment: .top) {
                Color.systemBackground
                Rectangle()
                    .fill(.backgroundWash)
                    .frame(height: 340)
            }
            .ignoresSafeArea()
        }
        // Before the add buttons, so the message sits above them, and moves down with them.
        .expenseDeletionMessages(for: viewModel.deletion, offset: addExpenseBarOffset)
        .safeAreaInset(edge: .bottom) {
            addExpenseBar
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
                // Keeps the mic label in place inside the bar while the bar moves.
                .geometryGroup()
                .offset(y: addExpenseBarOffset)
        }
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.safeAreaInsets.bottom
        } action: { newBottomSafeArea in
            bottomSafeArea = newBottomSafeArea
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                settingsButton
            }
        }
        .slidesTabBarAway(hidesBars)
        .animation(reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.9), value: hidesBars)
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

    private func open(_ expense: Expense) {
        viewModel.onUserDidTapExpense()
        router.path.append(HomeRoute.expense(expense, deletion: viewModel.deletion))
    }

    // Only on iPhone-width screens: a wide iPad has its tab bar at the top and room to spare.
    // With VoiceOver on, the bars stay where they can be found. A screen opened from Home
    // needs the tab bar back, because it would stay hidden there too.
    private var hidesBars: Bool {
        viewModel.areBarsHidden
            && horizontalSizeClass == .compact
            && !isVoiceOverOn
            && router.path.isEmpty
    }

    // The add buttons move down to take the tab bar's place.
    private var addExpenseBarOffset: CGFloat {
        guard hidesBars else {
            return 0
        }
        return max(bottomSafeArea - screenBottomSafeArea, 0)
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

    private var settingsButton: some View {
        Button {
            viewModel.onUserDidTapSettings()
            router.path.append(HomeRoute.settings)
        } label: {
            Label(String(localized: .settingsTitle), systemImage: "gearshape")
        }
        .tint(Color.label)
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
                VoiceEntryBarView(
                    isReady: viewModel.voiceAvailability == .available,
                    isCollapsed: hidesBars
                ) {
                    viewModel.onUserDidTapSayExpense()
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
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
