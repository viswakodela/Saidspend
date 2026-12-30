import CoreNavigation
import CoreVoice
import MobileDesignSystem
import SaidspendPreviews
import SaidspendRepository
import SaidspendShared
import SaidspendSharedUI
import SwiftUI

// Each part of Settings is added here with its own feature, so no row leads nowhere.
struct SettingsContentView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: SettingsViewModel

    init(
        repositories: Repositories,
        modelAvailability: any LanguageModelAvailability = SystemLanguageModelAvailability()
    ) {
        _viewModel = State(
            initialValue: SettingsViewModel(
                repositories: repositories,
                modelAvailability: modelAvailability
            )
        )
    }

    var body: some View {
        List {
            Group {
                voiceSection
                categoriesSection
                repeatingSection
                currencySection
                dataSection
                aboutSection
            }
            .listRowBackground(Color.secondarySystemGroupedBackground)
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .softTopScrollEdge()
        .background(Color.systemBackground)
        .navigationTitle(String(localized: .settingsTitle))
        .navigationBarTitleDisplayMode(.large)
        .toolbar(.hidden, for: .tabBar)
        .alert(
            String(localized: .settingsDeleteAllTitle),
            isPresented: $viewModel.isConfirmingDeleteAll
        ) {
            // Empty because tapping any alert button closes the alert.
            Button(String(localized: .settingsDeleteAllCancel), role: .cancel) {}
            Button(String(localized: .settingsDeleteAllConfirm), role: .destructive) {
                Task {
                    await viewModel.onUserDidConfirmDeleteAll()
                }
            }
        } message: {
            Text(.settingsDeleteAllMessage)
        }
        // With no buttons of its own, an alert shows OK.
        .alert(
            String(localized: .settingsDeleteAllErrorTitle),
            isPresented: $viewModel.isShowingDeleteAllError
        ) {} message: {
            Text(CommonStrings.expenseDetailSaveErrorMessage)
        }
        .task {
            await viewModel.onViewAppear()
        }
    }

    // MARK: - Pieces

    private var voiceSection: some View {
        Section {
            switch viewModel.voiceAvailability {
            case .available:
                valueRow(.voiceErrorAppleIntelligence) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(.success)
                            .frame(width: 8, height: 8)
                            .accessibilityHidden(true)
                        Text(.settingsVoiceReady)
                    }
                }
                voiceInputToggle
            case .notReady:
                valueRow(.voiceErrorAppleIntelligence) {
                    Text(.settingsVoiceNotReady)
                }
                voiceInputToggle
            case .unavailable:
                valueRow(.settingsVoiceInput) {
                    Text(.settingsVoiceUnavailable)
                }
            }
            valueRow(.settingsLanguage) {
                Text(.settingsLanguageEnglish)
            }
        } header: {
            header(.settingsVoiceTitle)
        } footer: {
            if let voiceFooter {
                Text(voiceFooter)
                    .textStyle(.footnote(color: .secondaryLabel))
            }
        }
    }

    private var voiceFooter: LocalizedStringResource? {
        switch viewModel.voiceAvailability {
        case .available:
            nil
        case .notReady:
            .settingsVoiceNotReadyHint
        case .unavailable:
            .settingsVoiceUnavailableHint
        }
    }

    private var voiceInputToggle: some View {
        Toggle(isOn: isVoiceInputOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text(.settingsVoiceInput)
                    .textStyle(.body())
                Text(.settingsVoiceInputDetail)
                    .textStyle(.footnote(color: .secondaryLabel))
            }
        }
        .tint(Color.systemGreen)
    }

    private var isVoiceInputOn: Binding<Bool> {
        Binding(
            get: {
                viewModel.isVoiceInputOn
            },
            set: { isOn in
                viewModel.onUserDidTurnVoiceInput(on: isOn)
            }
        )
    }

    private var categoriesSection: some View {
        Section {
            linkRow(
                .settingsCategoriesManage,
                value: viewModel.categoryCount?.formatted(),
                route: .categories
            )
        } header: {
            header(.settingsCategories)
        }
    }

    private var repeatingSection: some View {
        Section {
            linkRow(
                .settingsRepeatingExpenses,
                value: viewModel.repeatingExpenseCount?.formatted(),
                route: .repeatingExpenses
            )
        } header: {
            header(.settingsRepeating)
        }
    }

    private var currencySection: some View {
        Section {
            valueRow(.settingsCurrency) {
                Text(.settingsCurrencyAutomatic(viewModel.currencyCode))
            }
        } header: {
            header(.settingsCurrency)
        }
    }

    private var dataSection: some View {
        Section {
            Button {
                viewModel.onUserDidTapDeleteAll()
            } label: {
                Text(.settingsDeleteAll)
                    .textStyle(.body(color: .systemRed))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(.rect)
            }
        } header: {
            header(.settingsData)
        }
    }

    private var aboutSection: some View {
        Section {
            valueRow(.settingsVersion) {
                Text(verbatim: viewModel.version)
            }
            linkRow(.privacyTitle, route: .privacy)
        } header: {
            header(.settingsAbout)
        }
    }

    private func header(_ title: LocalizedStringResource) -> some View {
        Text(title)
            .textCase(nil)
            .textStyle(.footnote(color: .secondaryLabel))
    }

    private func linkRow(
        _ title: LocalizedStringResource,
        value: String? = nil,
        route: HomeRoute
    ) -> some View {
        Button {
            router.homePath.append(route)
        } label: {
            HStack {
                Text(title)
                    .textStyle(.body(color: .label))
                Spacer()
                if let value {
                    Text(value)
                        .textStyle(.body(color: .secondaryLabel))
                }
                Image(systemName: "chevron.right")
                    .textStyle(.footnote(color: .tertiaryLabel))
                    .accessibilityHidden(true)
            }
            .contentShape(.rect)
        }
    }

    private func valueRow(
        _ title: LocalizedStringResource,
        @ViewBuilder value: () -> some View
    ) -> some View {
        LabeledContent {
            value()
                .textStyle(.body(color: .secondaryLabel))
        } label: {
            Text(title)
                .textStyle(.body())
        }
    }
}

#if DEBUG
private struct PreviewAvailability: LanguageModelAvailability {
    let current: VoiceAvailability
}

private struct SettingsPreviewView: View {
    let availability: VoiceAvailability

    var body: some View {
        PreviewStoreView {
            SettingsPreviewContentView(availability: availability)
        }
        .environment(Router())
    }
}

// Reads the store that PreviewStoreView makes.
private struct SettingsPreviewContentView: View {
    @Environment(Repositories.self) private var repositories

    let availability: VoiceAvailability

    var body: some View {
        NavigationStack {
            SettingsContentView(
                repositories: repositories,
                modelAvailability: PreviewAvailability(current: availability)
            )
        }
    }
}

#Preview("Voice ready") {
    SettingsPreviewView(availability: .available)
}

#Preview("Voice ready, dark") {
    SettingsPreviewView(availability: .available)
        .preferredColorScheme(.dark)
}

#Preview("Voice not ready") {
    SettingsPreviewView(availability: .notReady)
}

#Preview("Voice not available") {
    SettingsPreviewView(availability: .unavailable)
}
#endif
