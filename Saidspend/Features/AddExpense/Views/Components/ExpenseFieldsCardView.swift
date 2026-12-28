import MobileDesignSystem
import SaidspendRepository
import SwiftUI

struct ExpenseFieldsCardView: View {
    @Binding var draft: ExpenseDraft
    let categories: [ExpenseCategory]

    /// Adds an Amount row. Leave it out when the amount has its own field outside the card.
    var amountText: Binding<String>? = nil

    /// Set when the date has to be chosen, such as a spoken one that couldn't be read. The Date
    /// row then shows a Choose button that calls it, in place of the date picker.
    var onUserDidTapChooseDate: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 0) {
            row(divider: true) {
                InputField(
                    style: .row(
                        label: String(localized: .manualEntryWhat),
                        placeholder: String(localized: .manualEntryRequired)
                    ),
                    text: $draft.title
                )
            }
            if let amountText {
                row(divider: true) {
                    InputField(
                        style: .amountRow(
                            label: String(localized: .manualEntryAmount),
                            currencySymbol: draft.currencySymbol,
                            placeholder: String(localized: .manualEntryAmountPlaceholder)
                        ),
                        formatter: AmountInputFormatter(fractionDigits: draft.currencyFractionDigits),
                        text: amountText
                    )
                }
            }
            row(divider: true) {
                InputField(
                    style: .row(
                        label: String(localized: .manualEntryWhere),
                        placeholder: String(localized: .manualEntryOptional)
                    ),
                    text: $draft.place
                )
            }
            row(divider: true) {
                Text(.manualEntryCategory)
                Spacer()
                Picker(String(localized: .manualEntryCategory), selection: $draft.categoryID) {
                    ForEach(categories) { category in
                        Text(verbatim: category.name)
                            .tag(Optional(category.id))
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .tint(.secondaryLabel)
                // A long name would wrap over the rows around it at the accessibility sizes.
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            }
            row(divider: true) {
                if let onUserDidTapChooseDate {
                    chooseDateRow(action: onUserDidTapChooseDate)
                } else {
                    DatePicker(
                        String(localized: .manualEntryDate),
                        selection: $draft.date,
                        displayedComponents: .date
                    )
                    .datePickerStyle(.compact)
                }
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
    }

    // MARK: - Pieces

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

#Preview("Light") {
    @Previewable @State var draft: ExpenseDraft = ExpenseDraft(title: "Dinner", place: "Sakura Sushi")
    ExpenseFieldsCardView(draft: $draft, categories: [])
        .padding()
        .background(Color.elevatedBackground)
}

#Preview("Dark") {
    @Previewable @State var draft: ExpenseDraft = ExpenseDraft(title: "Dinner", place: "Sakura Sushi")
    ExpenseFieldsCardView(draft: $draft, categories: [])
        .padding()
        .background(Color.elevatedBackground)
        .preferredColorScheme(.dark)
}
