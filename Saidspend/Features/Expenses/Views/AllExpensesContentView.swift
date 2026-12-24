import MobileDesignSystem
import SaidspendRepository
import SwiftUI

// A LazyVStack and not a List, which freezes with years of expenses.
struct AllExpensesContentView: View {
    @State private var viewModel: AllExpensesViewModel

    init(repositories: Repositories) {
        _viewModel = State(initialValue: AllExpensesViewModel(repositories: repositories))
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                heading
                if !viewModel.isShowingSearchResults {
                    MonthPillsView(viewModel: viewModel)
                        .padding(.top, 16)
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
                    ContentUnavailableView.search(text: viewModel.shownSearchQuery)
                } else if viewModel.hasLoaded, viewModel.days.isEmpty, !viewModel.isShowingSearchResults {
                    emptyMessage
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .swipeActionsInStack()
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

    @ViewBuilder
    private var upcomingSection: some View {
        sectionHeader(
            title: String(localized: .homeUpcomingTitle),
            detail: viewModel.upcoming.total.currency(viewModel.currencyCode, others: viewModel.upcoming.otherCurrencies)
        )
        rows(for: viewModel.upcoming.expenses, isUpcoming: true)
    }

    // The header and the rows go straight into the LazyVStack, so it creates each one only when needed.
    @ViewBuilder
    private func section(for day: ExpenseDay) -> some View {
        sectionHeader(
            title: day.titleWithDate(dateRanges: viewModel.dateRanges),
            detail: day.total.currency(viewModel.currencyCode, others: day.otherCurrencies)
        )
        rows(for: day.expenses, isUpcoming: false)
    }

    private func sectionHeader(title: String, detail: String) -> some View {
        GroupedSectionHeader(title: title, detail: detail)
            .padding(.horizontal, 16)
            .padding(.top, 20)
            .padding(.bottom, 8)
    }

    // An empty row that loads the next month when it scrolls into view. Its `id` changes with
    // every month added, so it goes on while it's still in view.
    private func endOfLoadedMonths(_ loadedMonths: LoadedMonths) -> some View {
        Color.clear
            .frame(height: 44)
            .accessibilityHidden(true)
            .task(id: loadedMonths) {
                await viewModel.onUserDidScrollToEnd()
            }
    }

    private func rows(for expenses: [Expense], isUpcoming: Bool) -> some View {
        ForEach(expenses) { expense in
            row(
                for: expense,
                isUpcoming: isUpcoming,
                isFirst: expense.id == expenses.first?.id,
                isLast: expense.id == expenses.last?.id
            )
        }
    }

    // The card is drawn row by row: only the first and last rows of a day have round corners.
    private func row(
        for expense: Expense,
        isUpcoming: Bool,
        isFirst: Bool,
        isLast: Bool
    ) -> some View {
        ExpenseRowView(
            expense: expense,
            isUpcoming: isUpcoming,
            dateRanges: viewModel.dateRanges,
            isInGroupedList: true
        )
        .padding(.horizontal, 16)
        .background(
            Color.secondarySystemGroupedBackground,
            in: UnevenRoundedRectangle(
                topLeadingRadius: isFirst ? 24 : 0,
                bottomLeadingRadius: isLast ? 24 : 0,
                bottomTrailingRadius: isLast ? 24 : 0,
                topTrailingRadius: isFirst ? 24 : 0
            )
        )
        .overlay(alignment: .bottom) {
            if !isLast {
                Divider()
                    .overlay(Color.separator)
                    .padding(.horizontal, 16)
            }
        }
        .deleteAction {
            Task {
                await viewModel.onUserDidTapDelete(expense)
            }
        }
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

    private var emptyMessage: some View {
        EmptyMessageCard(
            title: emptyMessageTitle,
            message: emptyMessageText
        )
        .foregroundStyle(.label)
        .padding(.top, 20)
    }
}

// Swipe actions outside a List need iOS 27. Older versions delete with a long press.
private extension View {
    @ViewBuilder
    func swipeActionsInStack() -> some View {
        if #available(iOS 27, *) {
            swipeActionsContainer()
        } else {
            self
        }
    }

    @ViewBuilder
    func deleteAction(_ delete: @escaping () -> Void) -> some View {
        if #available(iOS 27, *) {
            swipeActions(edge: .trailing) {
                Button(
                    String(localized: .expensesDelete),
                    systemImage: "trash",
                    action: delete
                )
                .tint(Color.systemRed)
            }
        } else {
            contextMenu {
                Button(
                    String(localized: .expensesDelete),
                    systemImage: "trash",
                    role: .destructive,
                    action: delete
                )
            }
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
