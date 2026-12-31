import MobileDesignSystem
import SaidspendRepository
import SaidspendShared
import SwiftUI

public struct ExpenseFieldsCardView: View {
    @Binding private var draft: ExpenseDraft
    private let categories: [ExpenseCategory]

    /// Creates the view model for the form that New Category… opens.
    private let makeCategoryFormViewModel: () -> CategoryFormViewModel

    /// Called with a category made from the Category menu, to add to `categories`. The card
    /// picks it on the draft itself.
    private let onUserDidCreateCategory: (ExpenseCategory) -> Void

    /// Adds an Amount row. Leave it out when the amount has its own field outside the card.
    private let amountText: Binding<String>?

    /// Set when the date has to be chosen, such as a spoken one that couldn't be read. The Date
    /// row then shows a Choose button that calls it, in place of the date picker.
    private let onUserDidTapChooseDate: (() -> Void)?

    /// Adds the Repeat row, and Ends and End date once it repeats.
    private let showsRepeat: Bool

    @State private var isCreatingCategory: Bool = false

    public init(
        draft: Binding<ExpenseDraft>,
        categories: [ExpenseCategory],
        makeCategoryFormViewModel: @escaping () -> CategoryFormViewModel,
        onUserDidCreateCategory: @escaping (ExpenseCategory) -> Void,
        amountText: Binding<String>? = nil,
        onUserDidTapChooseDate: (() -> Void)? = nil,
        showsRepeat: Bool = false
    ) {
        _draft = draft
        self.categories = categories
        self.makeCategoryFormViewModel = makeCategoryFormViewModel
        self.onUserDidCreateCategory = onUserDidCreateCategory
        self.amountText = amountText
        self.onUserDidTapChooseDate = onUserDidTapChooseDate
        self.showsRepeat = showsRepeat
    }

    public var body: some View {
        VStack(spacing: 0) {
            row(divider: true) {
                InputField(
                    style: .row(
                        label: String(localized: CommonStrings.fieldWhat),
                        placeholder: String(localized: .manualEntryRequired)
                    ),
                    text: $draft.title
                )
            }
            if let amountText {
                row(divider: true) {
                    InputField(
                        style: .amountRow(
                            label: String(localized: CommonStrings.fieldAmount),
                            currencySymbol: draft.currencySymbol,
                            placeholder: String(localized: CommonStrings.amountPlaceholder)
                        ),
                        formatter: AmountInputFormatter(fractionDigits: draft.currencyFractionDigits),
                        text: amountText
                    )
                }
            }
            row(divider: true) {
                InputField(
                    style: .row(
                        label: String(localized: CommonStrings.fieldWhere),
                        placeholder: String(localized: .manualEntryOptional)
                    ),
                    text: $draft.place
                )
            }
            row(divider: true) {
                Text(.manualEntryCategory)
                Spacer()
                categoryMenu
            }
            row(divider: true) {
                if let onUserDidTapChooseDate {
                    chooseDateRow(action: onUserDidTapChooseDate)
                } else {
                    DatePicker(
                        String(localized: CommonStrings.fieldDate),
                        selection: $draft.date,
                        displayedComponents: .date
                    )
                    .datePickerStyle(.compact)
                }
            }
            if showsRepeat {
                repeatRows
            }
            row(divider: false) {
                InputField(
                    style: .row(
                        label: String(localized: .manualEntryNotes),
                        placeholder: String(localized: .manualEntryOptional)
                    ),
                    text: $draft.notes
                )
            }
        }
        .textStyle(.body())
        .background(.secondarySystemGroupedBackground, in: .rect(cornerRadius: 26))
        .onChange(of: draft.date) {
            draft.keepEndDateAfterDate()
        }
        .bottomSheet(isPresented: $isCreatingCategory, height: .content) {
            CategoryFormView(viewModel: makeCategoryFormViewModel()) { category in
                onUserDidCreateCategory(category)
                draft.categoryID = category.id
            }
        }
    }

    // MARK: - Pieces

    // A menu around a picker, because a picker alone can't hold the New Category… button.
    private var categoryMenu: some View {
        Menu {
            Picker(String(localized: .manualEntryCategory), selection: $draft.categoryID) {
                ForEach(categories) { category in
                    Label(category.name, systemImage: category.symbolName)
                        .tag(Optional(category.id))
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
            Divider()
            Button(
                String(localized: CommonStrings.newCategory),
                systemImage: "plus"
            ) {
                isCreatingCategory = true
            }
        } label: {
            HStack(spacing: 6) {
                Text(verbatim: selectedCategoryName)
                    .textStyle(.body(color: .secondaryLabel, lineLimit: 1))
                Image(systemName: "chevron.up.chevron.down")
                    .textStyle(.footnote(color: .secondaryLabel))
                    .accessibilityHidden(true)
            }
            // Lines up with the Repeat and Ends pickers below, which have this inset built in.
            .padding(.trailing, 12)
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .tint(Color.label)
        // Keeps New Category… at the bottom when the menu opens upwards.
        .menuOrder(.fixed)
        .accessibilityLabel(String(localized: .manualEntryCategory))
        .accessibilityValue(selectedCategoryName)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private var selectedCategoryName: String {
        categories.first { $0.id == draft.categoryID }?.name ?? ""
    }

    @ViewBuilder
    private var repeatRows: some View {
        row(divider: true) {
            Text(.repeatTitle)
            Spacer()
            Picker(String(localized: .repeatTitle), selection: $draft.repeatFrequency) {
                Text(.repeatNever)
                    .tag(RepeatFrequency?.none)
                ForEach(RepeatFrequency.allCases, id: \.self) { frequency in
                    Text(verbatim: frequency.name)
                        .tag(Optional(frequency))
                }
            }
            .modifier(RowMenuStyle())
            // Without this, a longer choice wraps after the menu changes, though it has room.
            .fixedSize()
        }
        if draft.repeatSchedule != nil {
            row(divider: true) {
                Text(.repeatEnds)
                Spacer()
                Picker(String(localized: .repeatEnds), selection: $draft.hasEndDate) {
                    Text(.repeatEndsNever)
                        .tag(false)
                    Text(.repeatEndsOnADate)
                        .tag(true)
                }
                .modifier(RowMenuStyle())
                .fixedSize()
            }
        }
        if draft.hasEndDate {
            row(divider: true) {
                DatePicker(
                    String(localized: .repeatEndDate),
                    selection: $draft.endDate,
                    in: Calendar.current.startOfDay(for: draft.date)...,
                    displayedComponents: .date
                )
                .datePickerStyle(.compact)
            }
        }
    }

    @ViewBuilder
    private func chooseDateRow(action: @escaping () -> Void) -> some View {
        Text(.voiceConfirmDateNeeded)
        Spacer()
        Button(action: action) {
            Text(.voiceConfirmChooseDate)
                .textStyle(.body(color: .secondaryLabel))
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(.tertiarySystemFill, in: .rect(cornerRadius: 8))
                .overlay {
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(.tintColor, lineWidth: 2)
                }
        }
        .buttonStyle(.plain)
    }

    private func row<Content: View>(
        divider: Bool,
        @ViewBuilder content: () -> Content
    ) -> some View {
        HStack(spacing: 12) {
            content()
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, minHeight: 52)
        .overlay(alignment: .bottom) {
            if divider {
                Rectangle()
                    .fill(.separator)
                    .frame(height: 1)
                    .padding(.leading, 16)
            }
        }
    }
}

// The menu at the end of a row.
private struct RowMenuStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .pickerStyle(.menu)
            .labelsHidden()
            .tint(.secondaryLabel)
            // A long name would wrap over the rows around it at the accessibility sizes.
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}

#if DEBUG
#Preview("Repeats") {
    @Previewable @State var draft: ExpenseDraft = ExpenseDraft(
        title: "Rent",
        repeatSchedule: RepeatSchedule(frequency: .everyMonth, endDate: .now)
    )
    CategoryFormPreviewView { viewModel in
        ExpenseFieldsCardView(
            draft: $draft,
            categories: [],
            makeCategoryFormViewModel: { viewModel },
            onUserDidCreateCategory: { _ in },
            showsRepeat: true
        )
        .padding()
        .background(Color.elevatedBackground)
    }
}

#Preview("Light") {
    @Previewable @State var draft: ExpenseDraft = ExpenseDraft(title: "Dinner", place: "Sakura Sushi")
    CategoryFormPreviewView { viewModel in
        ExpenseFieldsCardView(
            draft: $draft,
            categories: [],
            makeCategoryFormViewModel: { viewModel },
            onUserDidCreateCategory: { _ in }
        )
        .padding()
        .background(Color.elevatedBackground)
    }
}

#Preview("Dark") {
    @Previewable @State var draft: ExpenseDraft = ExpenseDraft(title: "Dinner", place: "Sakura Sushi")
    CategoryFormPreviewView { viewModel in
        ExpenseFieldsCardView(
            draft: $draft,
            categories: [],
            makeCategoryFormViewModel: { viewModel },
            onUserDidCreateCategory: { _ in }
        )
        .padding()
        .background(Color.elevatedBackground)
    }
    .preferredColorScheme(.dark)
}
#endif
