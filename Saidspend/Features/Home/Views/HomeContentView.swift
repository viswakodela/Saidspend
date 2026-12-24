import MobileDesignSystem
import SwiftUI

// The Home screen itself. It owns the view model, built once from what
// HomeView passes in (see HomeView for why it's split this way).
struct HomeContentView: View {
    @Environment(Router.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var viewModel: HomeViewModel
    @State private var addExpenseBarHeight: CGFloat = 0
    @State private var bottomSafeArea: CGFloat = 0
    @State private var tallestBottomSafeArea: CGFloat = 0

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
                if viewModel.showsSeeAllExpenses {
                    DisclosureButton(String(localized: .homeSeeAllExpenses)) {
                        router.path.append(HomeRoute.allExpenses)
                    }
                    .padding(.top, 4)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24 + addExpenseBarHeight + tallestBottomSafeArea)
        }
        .onScrollDistanceChange { distance in
            viewModel.onUserDidScroll(to: distance)
        }
        .softTopScrollEdge()
        // The list ignores the bottom safe area and leaves its own space there. The safe area
        // shrinks when the tab bar hides, which would make the list jump.
        .ignoresSafeArea(.container, edges: .bottom)
        .background {
            ZStack(alignment: .top) {
                Color.systemBackground
                Rectangle()
                    .fill(.backgroundWash)
                    .frame(height: 340)
            }
            .ignoresSafeArea()
        }
        .overlay(alignment: .bottom) {
            addExpenseBar
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.size.height
                } action: { newHeight in
                    addExpenseBarHeight = newHeight
                }
                // The safe area changes at once when the tab bar hides. Its own padding lets the bar glide.
                .padding(.bottom, bottomSafeArea)
                .ignoresSafeArea(.container, edges: .bottom)
        }
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.safeAreaInsets.bottom
        } action: { newBottomSafeArea in
            onBottomSafeAreaChange(newBottomSafeArea)
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .toolbar(hidesBars ? .hidden : .automatic, for: .tabBar)
        .animation(barsAnimation, value: hidesBars)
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

    // Only on iPhone-width screens: a wide iPad has its tab bar at the top and room to spare.
    // With VoiceOver on, the bars stay where they can be found. A screen opened from Home
    // needs the tab bar back, because it would stay hidden there too.
    private var hidesBars: Bool {
        viewModel.areBarsHidden
            && horizontalSizeClass == .compact
            && !isVoiceOverOn
            && router.path.isEmpty
    }

    private var barsAnimation: Animation? {
        reduceMotion ? nil : .smooth(duration: 0.35)
    }

    // The first size sets the layout, so only later ones animate. The space under the list
    // keeps the tallest size, the one with the tab bar showing, so it never changes.
    private func onBottomSafeAreaChange(_ newBottomSafeArea: CGFloat) {
        withAnimation(tallestBottomSafeArea == 0 ? nil : barsAnimation) {
            bottomSafeArea = newBottomSafeArea
        }
        tallestBottomSafeArea = max(tallestBottomSafeArea, newBottomSafeArea)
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
