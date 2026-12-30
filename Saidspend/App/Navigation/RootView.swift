import SaidspendPreviews
import SwiftUI

// Onboarding until it's skipped or finished, then the app itself. Home isn't built before that,
// so it never shows for a moment first.
struct RootView: View {
    let onboardingViewModel: OnboardingViewModel

    var body: some View {
        ZStack {
            if onboardingViewModel.isPresented {
                OnboardingView(viewModel: onboardingViewModel)
                    .transition(.opacity)
            } else {
                RootTabView()
                    .transition(.opacity)
            }
        }
        .animation(.default, value: onboardingViewModel.isPresented)
    }
}

#if DEBUG
#Preview {
    PreviewStoreView {
        RootView(onboardingViewModel: OnboardingViewModel(isPresented: true))
    }
}
#endif
