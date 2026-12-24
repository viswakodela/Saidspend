import MobileDesignSystem
import SaidspendRepository
import SwiftUI

struct AllExpensesContentView: View {
    @State private var viewModel: AllExpensesViewModel

    init(repositories: Repositories) {
        _viewModel = State(initialValue: AllExpensesViewModel(repositories: repositories))
    }

    var body: some View {
        List {
            heading
            if !viewModel.isShowingSearchResults {
                monthPills
            }
            if !viewModel.upcoming.isEmpty {
                upcomingSection
            }
            ForEach(viewModel.days) { day in
                section(for: day)
            }
            if let loadedMonths = viewModel.loadedMonths, loadedMonths.hasMore {
                endOfLoadedMonths(loadedMonths)
            }
            if viewModel.hasNoSearchResults {
                noSearchResults
            } else if viewModel.hasLoaded, viewModel.days.isEmpty, !viewModel.isShowingSearchResults {
                emptyMessage
            }
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(.compact)
        .contentMargins(.top, 8, for: .scrollContent)
        .scrollContentBackground(.hidden)
        .background(Color.systemBackground)
        .navigationTitle(navigationTitle)
        .navigationBarTitleDisplayMode(.inline)
        // Without a placement, iOS 26 puts the search bar at the bottom of the screen.
        .searchable(text: $viewModel.searchText, placement: .navigationBarDrawer(displayMode: .always))
        // Keeps the filter button on screen while searching, because it narrows down the search too.
        .searchPresentationToolbarBehavior(.avoidHidingContent)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                filterMenu
            }
        }
        .glassMessage(
            item: $viewModel.deletedExpense,
            message: String(localized: .expensesDeletedMessage),
            actionTitle: String(localized: .expensesDeletedUndo)
        ) { expense in
            Task {
                await viewModel.onUserDidUndoDelete(expense)
            }
        }
        // With no buttons of its own, an alert shows OK.
        .alert(String(localized: .expensesDeleteErrorTitle), isPresented: $viewModel.isShowingDeleteError) {}
        .alert(
            String(localized: .expensesUndoErrorTitle),
            isPresented: $viewModel.isShowingUndoError,
            presenting: viewModel.expenseNotRestored
        ) { expense in
            Button(String(localized: .expensesUndoErrorCancel), role: .cancel) {}
            Button(String(localized: .expensesUndoErrorTryAgain)) {
                Task {
                    await viewModel.onUserDidUndoDelete(expense)
                }
            }
        }
        .task {
            await viewModel.onViewAppear()
            await viewModel.reloadOnChanges()
        }
        .task(id: viewModel.searchText) {
            await viewModel.onUserDidChangeSearchText()
        }
    }

    // MARK: - Pieces

    // A search covers all months, so the title doesn't name one.
    private var navigationTitle: String {
        guard !viewModel.isShowingSearchResults else {
            return String(localized: .expensesTitle)
        }
        guard case .month(let month) = viewModel.shownFilter.month else {
            return String(localized: .expensesMonthAllTime)
        }
        return month.formatted(.dateTime.month(.wide).year())
    }

    // In a header, because the list rounds its rows and would cut off the pills at the sides.
    private var monthPills: some View {
        Section {
        } header: {
            MonthPillsView(viewModel: viewModel)
                .textCase(nil)
                .listRowInsets(EdgeInsets())
        }
    }

    private var filterMenu: some View {
        Menu {
            Picker(String(localized: .expensesFilterTitle), selection: categorySelection) {
                Text(.expensesFilterAll)
                    .tag(ExpenseCategory.ID?.none)
                ForEach(viewModel.categories) { category in
                    Label(category.name, systemImage: category.symbolName)
                        .tag(Optional(category.id))
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
            Label(
                String(localized: .expensesFilterTitle),
                systemImage: viewModel.selectedCategory == nil
                    ? "line.3.horizontal.decrease"
                    : "line.3.horizontal.decrease.circle.fill"
            )
        }
        .tint(Color.label)
        .accessibilityValue(viewModel.selectedCategory?.name ?? String(localized: .expensesFilterAll))
    }

    private var categorySelection: Binding<ExpenseCategory.ID?> {
        Binding(
            get: {
                viewModel.selectedCategoryID
            },
            set: { categoryID in
                Task {
                    await viewModel.onUserDidSelectCategory(categoryID)
                }
            }
        )
    }

    private var heading: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline) {
                title
                Spacer()
                total
            }
            VStack(alignment: .leading) {
                title
                total
            }
        }
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }

    private var title: some View {
        Text(.expensesTitle)
            .textCase(nil)
            .textStyle(.largeTitle(lineLimit: 1))
            .textDesign(.system)
            .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private var total: some View {
        if viewModel.hasLoaded {
            Text(viewModel.total.currency(viewModel.currencyCode, others: viewModel.otherCurrencies))
                .textStyle(.callout(color: .secondaryLabel, lineLimit: 1))
        }
    }

    private var upcomingSection: some View {
        Section {
            ForEach(viewModel.upcoming.expenses) { expense in
                row(for: expense, isUpcoming: true)
            }
        } header: {
            GroupedSectionHeader(
                title: String(localized: .homeUpcomingTitle),
                detail: viewModel.upcoming.total.currency(viewModel.currencyCode, others: viewModel.upcoming.otherCurrencies)
            )
        }
    }

    private func section(for day: ExpenseDay) -> some View {
        Section {
            ForEach(day.expenses) { expense in
                row(for: expense, isUpcoming: false)
            }
        } header: {
            GroupedSectionHeader(
                title: day.titleWithDate(dateRanges: viewModel.dateRanges),
                detail: day.total.currency(viewModel.currencyCode, others: day.otherCurrencies)
            )
        }
    }

    // An empty row that loads the next month when it scrolls into view. Its `id` changes with
    // every month added, so it goes on while it's still in view.
    private func endOfLoadedMonths(_ loadedMonths: LoadedMonths) -> some View {
        Color.clear
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .accessibilityHidden(true)
            .task(id: loadedMonths) {
                await viewModel.onUserDidScrollToEnd()
            }
    }

    private func row(
        for expense: Expense,
        isUpcoming: Bool
    ) -> some View {
        ExpenseRowView(
            expense: expense,
            isUpcoming: isUpcoming,
            dateRanges: viewModel.dateRanges,
            isInGroupedList: true
        )
        .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
        .listRowBackground(Color.secondarySystemGroupedBackground)
        .listRowSeparatorTint(Color.separator)
        .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
        .swipeActions(edge: .trailing) {
            deleteButton(for: expense)
        }
    }

    // Not the destructive role: that removes the row before the store has deleted it, so the
    // row would jump back if deleting fails.
    private func deleteButton(for expense: Expense) -> some View {
        Button(String(localized: .expensesDelete), systemImage: "trash") {
            Task {
                await viewModel.onUserDidTapDelete(expense)
            }
        }
        .tint(Color.systemRed)
    }

    private var noSearchResults: some View {
        ContentUnavailableView.search(text: viewModel.shownSearchQuery)
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }

    private var emptyMessageTitle: String {
        guard case .month(let month) = viewModel.shownFilter.month else {
            return String(localized: .expensesEmptyAllTitle)
        }
        guard viewModel.isShowingThisMonth else {
            return String(localized: .expensesEmptyPastMonthTitle(month.formatted(.dateTime.month(.wide).year())))
        }
        return String(localized: .homeRecentEmptyTitle(month.formatted(.dateTime.month(.wide))))
    }

    private var emptyMessageText: String {
        if let category = viewModel.shownCategory {
            return String(localized: .expensesEmptyCategoryMessage(category.name))
        }
        guard case .month = viewModel.shownFilter.month else {
            return String(localized: .expensesEmptyAllMessage)
        }
        return viewModel.isShowingThisMonth
            ? String(localized: .expensesEmptyMessage)
            : String(localized: .expensesEmptyPastMonthMessage)
    }

    // In a header, because the list rounds its rows and would cut off the card's corners.
    private var emptyMessage: some View {
        Section {
        } header: {
            EmptyMessageCard(
                title: emptyMessageTitle,
                message: emptyMessageText
            )
            .foregroundStyle(.label)
            .listRowInsets(EdgeInsets())
        }
    }
}

#if DEBUG
#Preview("Sample data") {
    PreviewStoreView {
        NavigationStack {
            AllExpensesView()
        }
    }
}

#Preview("Sample data, dark") {
    PreviewStoreView {
        NavigationStack {
            AllExpensesView()
        }
    }
    .preferredColorScheme(.dark)
}

#Preview("Empty") {
    PreviewStoreView(sampleData: false) {
        NavigationStack {
            AllExpensesView()
        }
    }
}
#endif
