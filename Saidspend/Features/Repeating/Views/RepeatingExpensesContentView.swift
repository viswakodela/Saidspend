import MobileDesignSystem
import SaidspendRepository
import SwiftUI

struct RepeatingExpensesContentView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: RepeatingExpensesViewModel

    init(repositories: Repositories) {
        _viewModel = State(initialValue: RepeatingExpensesViewModel(repositories: repositories))
    }

    var body: some View {
        List {
            if viewModel.isEmpty {
                emptyMessage
            } else if viewModel.hasLoaded {
                rows
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .softTopScrollEdge()
        .background(Color.systemBackground)
        .navigationTitle(String(localized: .repeatingListTitle))
        .navigationBarTitleDisplayMode(.large)
        .toolbar(.hidden, for: .tabBar)
        .alert(
            String(localized: .repeatingStopTitle(viewModel.expenseToStop?.displayName ?? "")),
            isPresented: $viewModel.isConfirmingStop,
            presenting: viewModel.expenseToStop
        ) { repeatingExpense in
            // Empty because tapping any alert button closes the alert.
            Button(String(localized: .repeatingCancel), role: .cancel) {}
            Button(String(localized: .repeatingStop), role: .destructive) {
                Task {
                    await viewModel.onUserDidConfirmStop(repeatingExpense)
                }
            }
        } message: { _ in
            Text(.repeatingStopMessage)
        }
        // With no buttons of its own, an alert shows OK.
        .alert(
            String(localized: .repeatingListStopErrorTitle),
            isPresented: $viewModel.isShowingStopError
        ) {} message: {
            Text(.expenseDetailSaveErrorMessage)
        }
        // For an expense deleted on the screen a row opens.
        .expenseDeletionMessages(for: viewModel.deletion)
        .task {
            await viewModel.onViewAppear()
            await viewModel.reloadOnChanges()
        }
    }

    // MARK: - Pieces

    private var rows: some View {
        Section {
            ForEach(viewModel.repeatingExpenses) { upcoming in
                row(for: upcoming)
            }
            .listRowBackground(Color.secondarySystemGroupedBackground)
        } footer: {
            Text(.repeatingListNote)
                .textStyle(.footnote(color: .secondaryLabel))
        }
    }

    private var emptyMessage: some View {
        EmptyMessageCard(
            title: String(localized: .repeatingListEmptyTitle),
            message: String(localized: .repeatingListEmptyMessage)
        )
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.clear)
    }

    // Opens the next expense, which can be changed or deleted there.
    private func row(for upcoming: UpcomingRepeatingExpense) -> some View {
        Button {
            router.path.append(HomeRoute.expense(upcoming.nextExpense, deletion: viewModel.deletion))
        } label: {
            RowItem(style: style(for: upcoming))
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
        // The line between rows starts under the symbol, not under the name.
        .alignmentGuide(.listRowSeparatorLeading) { dimensions in
            dimensions[.leading]
        }
        .swipeActions(edge: .trailing) {
            // Not a destructive button: a List takes the row away for one, before the alert's answer.
            Button(String(localized: .repeatingStop)) {
                viewModel.onUserDidTapStop(upcoming.repeatingExpense)
            }
            .tint(Color.systemRed)
        }
    }

    private func style(for upcoming: UpcomingRepeatingExpense) -> RowItem.Style {
        let repeatingExpense: RepeatingExpense = upcoming.repeatingExpense
        let nextExpense: Expense = upcoming.nextExpense
        let nextAmount: String = nextExpense.amount.currency(nextExpense.currencyCode)
        let usualAmount: String = repeatingExpense.amount.currency(repeatingExpense.currencyCode)
        return .groupedDetails(
            systemName: repeatingExpense.category.symbolName,
            title: repeatingExpense.displayName,
            details: [
                howOften(repeatingExpense.schedule),
                String(localized: .repeatingListNext(viewModel.dateRanges.shortText(for: nextExpense.date))),
            ],
            value: String(localized: .expenseAmountSpent(nextAmount)),
            valueDetail: upcoming.hasUsualAmount ? nil : String(localized: .repeatingListUsually(usualAmount))
        )
    }

    /// "Every month", or "Every month until Nov 2027" when it ends.
    private func howOften(_ schedule: RepeatSchedule) -> String {
        guard let endDate = schedule.endDate else {
            return schedule.frequency.name
        }
        let lastMonth: String = endDate.formatted(.dateTime.month(.abbreviated).year())
        return String(localized: .repeatingListUntil(schedule.frequency.name, lastMonth))
    }
}
