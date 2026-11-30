import MobileDesignSystem
import SaidspendRepository
import SwiftUI

// The manual entry form, shown as a sheet over Home.
struct ManualEntryContentView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: ManualEntryViewModel

    init(repositories: Repositories) {
        _viewModel = State(initialValue: ManualEntryViewModel(repositories: repositories))
    }

    var body: some View {
        @Bindable var viewModel: ManualEntryViewModel = viewModel
        NavigationStack {
            Form {
                Section {
                    TextField(
                        String(localized: .manualEntryAmount),
                        value: $viewModel.draft.amount,
                        format: .currency(code: viewModel.draft.currencyCode)
                    )
                    .keyboardType(.decimalPad)
                    .textStyle(.title2())
                }
                Section {
                    TextField(String(localized: .manualEntryWhat), text: $viewModel.draft.title)
                    TextField(String(localized: .manualEntryWhere), text: $viewModel.draft.place)
                    DatePicker(
                        String(localized: .manualEntryDate),
                        selection: $viewModel.draft.date,
                        displayedComponents: .date
                    )
                }
                Section {
                    TextField(
                        String(localized: .manualEntryNotes),
                        text: $viewModel.draft.notes,
                        axis: .vertical
                    )
                }
            }
            .navigationTitle(String(localized: .manualEntryTitle))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: .manualEntryCancel), role: .cancel) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: .manualEntrySave)) {
                        Task {
                            if await viewModel.save() {
                                dismiss()
                            }
                        }
                    }
                    .disabled(!viewModel.canSave)
                }
            }
        }
    }
}

#Preview("Light") {
    PreviewStoreView {
        ManualEntryView()
    }
}

#Preview("Dark") {
    PreviewStoreView {
        ManualEntryView()
    }
    .preferredColorScheme(.dark)
}
