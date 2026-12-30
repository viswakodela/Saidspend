import CoreVoice
import MobileDesignSystem
import SwiftUI

// The two screens a new user sees before Home. The app creates the view model, because it
// also decides whether onboarding or Home shows (see RootView).
struct OnboardingView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let viewModel: OnboardingViewModel

    var body: some View {
        VStack(spacing: 0) {
            topBar
                .readableWidth()
            TabView(selection: step) {
                AddingExpensesStepView(viewModel: viewModel)
                    .tag(OnboardingStep.addingExpenses)
                PrivacyStepView(viewModel: viewModel)
                    .tag(OnboardingStep.privacy)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            button
                .readableWidth()
                .padding(.top, 8)
                .padding(.bottom, 12)
        }
        .background(Color.systemBackground)
        .animation(reduceMotion ? nil : .default, value: viewModel.step)
    }

    // MARK: - Pieces

    private var step: Binding<OnboardingStep> {
        Binding(
            get: { viewModel.step },
            set: { viewModel.onUserDidSwipe(to: $0) }
        )
    }

    private var topBar: some View {
        HStack {
            StepDotsView(step: viewModel.step)
            Spacer()
            if viewModel.step == .addingExpenses {
                Button {
                    viewModel.onUserDidTapSkip()
                } label: {
                    Text(.onboardingSkip)
                        .textStyle(.body(color: .label))
                        .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
        .frame(minHeight: 44)
    }

    private var button: some View {
        switch viewModel.step {
        case .addingExpenses:
            PrimaryButton(String(localized: .onboardingContinue)) {
                viewModel.onUserDidTapContinue()
            }
        case .privacy:
            PrimaryButton(String(localized: .onboardingGetStarted)) {
                viewModel.onUserDidTapGetStarted()
            }
        }
    }
}

extension View {
    /// The side margins of onboarding, and a column that stays easy to read on iPad.
    func readableWidth() -> some View {
        frame(maxWidth: 480)
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity)
    }
}

#if DEBUG
#Preview("Voice ready") {
    OnboardingViewModelPreviewView(voiceAvailability: .available) { viewModel in
        OnboardingView(viewModel: viewModel)
    }
}

#Preview("No voice, dark") {
    OnboardingViewModelPreviewView(voiceAvailability: .unavailable) { viewModel in
        OnboardingView(viewModel: viewModel)
    }
    .preferredColorScheme(.dark)
}

#Preview("Largest text") {
    OnboardingViewModelPreviewView(voiceAvailability: .notReady) { viewModel in
        OnboardingView(viewModel: viewModel)
    }
    .environment(\.dynamicTypeSize, .accessibility5)
}
#endif
