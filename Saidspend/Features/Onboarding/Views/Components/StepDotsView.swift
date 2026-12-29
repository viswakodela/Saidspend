import MobileDesignSystem
import SwiftUI

/// One dot per onboarding screen, with a long one for the screen that's showing.
struct StepDotsView: View {
    let step: OnboardingStep

    var body: some View {
        HStack(spacing: 6) {
            ForEach(OnboardingStep.allCases, id: \.self) { dot in
                Capsule()
                    .fill(dot == step ? Color.label : Color.waveformInactive)
                    .frame(width: dot == step ? 22 : 6, height: 6)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text(.onboardingStep(step.number, OnboardingStep.allCases.count)))
    }
}

#Preview("Light") {
    StepDotsView(step: .addingExpenses)
        .padding()
        .background(Color.systemBackground)
}

#Preview("Dark") {
    StepDotsView(step: .privacy)
        .padding()
        .background(Color.systemBackground)
        .preferredColorScheme(.dark)
}
