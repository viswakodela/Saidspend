import CoreVoice
import MobileDesignSystem
import SwiftUI

/// The first onboarding screen: how to add an expense. By voice where that can work, now or once
/// Apple Intelligence is ready, and otherwise by typing.
struct AddingExpensesStepView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let viewModel: OnboardingViewModel

    var body: some View {
        if viewModel.canUseVoice {
            OnboardingPageView(
                title: .onboardingVoiceTitle,
                message: .onboardingVoiceMessage,
                note: viewModel.isVoiceNotReadyYet ? .onboardingVoiceNotReady : nil
            ) {
                example {
                    SpokenExampleView()
                }
            }
        } else {
            OnboardingPageView(title: .onboardingTypedTitle, message: .onboardingTypedMessage) {
                example {
                    TypedExampleView()
                        .frame(maxWidth: cardWidth(270))
                }
            }
        }
    }

    // MARK: - Pieces

    // What the user puts in at the left, and the expense it becomes at the right.
    private func example(@ViewBuilder input: () -> some View) -> some View {
        VStack(spacing: 14) {
            input()
                .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "arrow.down")
                .textStyle(.headline(color: .secondaryLabel))
                .accessibilityHidden(true)
            ExampleExpenseView()
                .frame(maxWidth: cardWidth(260))
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        // It's a picture of the idea. Any larger, its tags no longer fit on a line.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    // Large text needs the whole width.
    private func cardWidth(_ width: CGFloat) -> CGFloat {
        dynamicTypeSize.isAccessibilitySize ? .infinity : width
    }
}

#if DEBUG
#Preview("Voice ready") {
    OnboardingViewModelPreviewView(voiceAvailability: .available) { viewModel in
        AddingExpensesStepView(viewModel: viewModel)
    }
}

#Preview("Voice not ready, dark") {
    OnboardingViewModelPreviewView(voiceAvailability: .notReady) { viewModel in
        AddingExpensesStepView(viewModel: viewModel)
    }
    .preferredColorScheme(.dark)
}

#Preview("No voice") {
    OnboardingViewModelPreviewView(voiceAvailability: .unavailable) { viewModel in
        AddingExpensesStepView(viewModel: viewModel)
    }
}
#endif
