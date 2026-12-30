import CoreNavigation
import MobileDesignSystem
import SaidspendRepository
import SaidspendShared
import SaidspendSharedUI
import SwiftUI

struct RepeatingExpensesContentView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: RepeatingExpensesViewModel

    init(repositories: Repositories, deletion: ExpenseDeletionState) {
        _viewModel = State(initialValue: RepeatingExpensesViewModel(repositories: repositories, deletion: deletion))
    }

    var body: some View {
        Group {
            if viewModel.isEmpty {
                emptyMessage
            } else {
                list
            }
        }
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
            Button(String(localized: CommonStrings.repeatingCancel), role: .cancel) {}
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
            Text(CommonStrings.expenseDetailSaveErrorMessage)
        }
        // For an expense deleted on the screen a row opens.
        .expenseDeletionMessages(for: viewModel.deletion, isOnTop: router.isOnTop(.repeatingExpenses))
        .task {
            await viewModel.onViewAppear()
            await viewModel.reloadOnChanges()
        }
    }

    // MARK: - Pieces

    private var list: some View {
        List {
            if viewModel.hasLoaded {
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
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
    }

    // Not in the List, which cuts off the corners of the dashed card.
    private var emptyMessage: some View {
        ScrollView {
            EmptyMessageCard(
                title: String(localized: .repeatingListEmptyTitle),
                message: String(localized: .repeatingListEmptyMessage)
            )
            .foregroundStyle(.label)
            .padding(16)
        }
    }

    // Opens the next expense, which can be changed or deleted there.
    private func row(for upcoming: UpcomingRepeatingExpense) -> some View {
        Button {
            router.homePath.append(.expense(id: upcoming.nextExpense.id))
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
            value: String(localized: CommonStrings.expenseAmountSpent(nextAmount)),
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
