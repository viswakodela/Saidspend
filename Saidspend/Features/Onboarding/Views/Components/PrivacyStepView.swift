import CoreVoice
import MobileDesignSystem
import SwiftUI

/// The second onboarding screen: where expenses are kept. Without voice, the first card is about
/// tracking instead of Apple Intelligence.
struct PrivacyStepView: View {
    let viewModel: OnboardingViewModel

    var body: some View {
        OnboardingPageView(
            title: .onboardingPrivacyTitle,
            message: viewModel.canUseVoice ? .onboardingPrivacyVoiceMessage : .onboardingPrivacyTypedMessage
        ) {
            VStack(spacing: 10) {
                if viewModel.canUseVoice {
                    PrivacyCardView(
                        badge: .onboardingOnDeviceBadge,
                        isAccented: true,
                        title: .onboardingOnDeviceTitle,
                        message: .onboardingOnDeviceMessage
                    )
                } else {
                    PrivacyCardView(
                        badge: .onboardingTrackingBadge,
                        isAccented: true,
                        title: .onboardingTrackingTitle,
                        message: .onboardingTrackingMessage
                    )
                }
                PrivacyCardView(
                    badge: .onboardingStorageBadge,
                    title: .onboardingStorageTitle,
                    message: .onboardingStorageMessage
                )
                PrivacyCardView(
                    badge: .onboardingCurrencyBadge,
                    title: .onboardingCurrencyTitle,
                    message: .onboardingCurrencyMessage
                )
            }
        }
    }
}

#if DEBUG
#Preview("With voice") {
    OnboardingViewModelPreviewView(voiceAvailability: .available) { viewModel in
        PrivacyStepView(viewModel: viewModel)
    }
}

#Preview("No voice, dark") {
    OnboardingViewModelPreviewView(voiceAvailability: .unavailable) { viewModel in
        PrivacyStepView(viewModel: viewModel)
    }
    .preferredColorScheme(.dark)
}
#endif
