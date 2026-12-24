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
            if !viewModel.upcoming.isEmpty {
                upcomingSection
            }
            ForEach(viewModel.days) { day in
                section(for: day)
            }
            if viewModel.hasLoaded, viewModel.days.isEmpty {
                emptyMessage
            }
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(.compact)
        .contentMargins(.top, 8, for: .scrollContent)
        .scrollContentBackground(.hidden)
        .background(Color.systemBackground)
        .navigationTitle(viewModel.dateRanges.now.formatted(.dateTime.month(.wide).year()))
        .navigationBarTitleDisplayMode(.inline)
        .glassMessage(
            item: $viewModel.deletedExpense,
            message: String(localized: .expensesDeletedMessage),
            actionTitle: String(localized: .expensesDeletedUndo)
        ) { expense in
            undoDelete(of: expense)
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
                undoDelete(of: expense)
            }
        }
        .task {
            await viewModel.onViewAppear()
            await viewModel.reloadOnChanges()
        }
    }

    // MARK: - Pieces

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

    private func row(
        for expense: Expense,
        isUpcoming: Bool
    ) -> some View {
        ExpenseRowView(
            expense: expense,
            isUpcoming: isUpcoming,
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

    // In a header, because the list rounds its rows and would cut off the card's corners.
    private var emptyMessage: some View {
        Section {
        } header: {
            EmptyMessageCard(
                title: String(localized: .homeRecentEmptyTitle(viewModel.dateRanges.now.formatted(.dateTime.month(.wide)))),
                message: String(localized: .expensesEmptyMessage)
            )
            .foregroundStyle(.label)
            .listRowInsets(EdgeInsets())
        }
    }

    // MARK: - Undo

    private func undoDelete(of expense: Expense) {
        Task {
            await viewModel.onUserDidTapUndo(expense)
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
