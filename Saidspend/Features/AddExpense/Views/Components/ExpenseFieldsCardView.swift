import MobileDesignSystem
import SaidspendRepository
import SwiftUI

struct ExpenseFieldsCardView: View {
    @Binding var draft: ExpenseDraft
    let categories: [ExpenseCategory]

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
            }
            row(divider: true) {
                DatePicker(
                    String(localized: .manualEntryDate),
                    selection: $draft.date,
                    displayedComponents: .date
                )
                .datePickerStyle(.compact)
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
