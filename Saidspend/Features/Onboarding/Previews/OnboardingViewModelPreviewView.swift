#if DEBUG
import CoreVoice
import MobileDesignSystem
import SwiftUI

// Builds an onboarding view model for one voice state, whatever this Mac can do.
struct OnboardingViewModelPreviewView<Content: View>: View {
    @State private var viewModel: OnboardingViewModel
    private let content: (OnboardingViewModel) -> Content

    init(
        voiceAvailability: VoiceAvailability,
        @ViewBuilder content: @escaping (OnboardingViewModel) -> Content
    ) {
        DesignSystem.registerFonts()
        _viewModel = State(
            initialValue: OnboardingViewModel(
                isPresented: true,
                modelAvailability: SimulatedAvailability(current: voiceAvailability)
            )
        )
        self.content = content
    }

    var body: some View {
        content(viewModel)
            .background(Color.systemBackground)
    }
}
#endif
