import SwiftUI

// Onboarding until it's skipped or finished, then the app itself. Home isn't built before that,
// so it never shows for a moment first.
struct RootView: View {
    let onboarding: OnboardingViewModel

    var body: some View {
        ZStack {
            if onboarding.isPresented {
                OnboardingView(viewModel: onboarding)
                    .transition(.opacity)
            } else {
                RootTabView()
                    .transition(.opacity)
            }
        }
        .animation(.default, value: onboarding.isPresented)
    }
}

#if DEBUG
#Preview {
    PreviewStoreView {
        RootView(onboarding: OnboardingViewModel(isPresented: true))
    }
}
#endif
