import MobileDesignSystem
import SwiftUI

// The "Tap to say an expense" capsule from the Home artboard: a primary
// button colour bar with the accent-gradient mic circle at its start.
struct VoiceEntryBarView: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: "mic")
                    .textStyle(.subheadline(color: .onAccent))
                    .frame(width: 36, height: 36)
                    .background(.accentGradient, in: .circle)
                    .accessibilityHidden(true)
                Text(.homeSayExpense)
                    .textStyle(.subheadline(color: .onPrimaryButton, lineLimit: 1))
                    .textCase(.uppercase)
                Spacer(minLength: 0)
            }
            .padding(.leading, 12)
            .padding(.trailing, 18)
            .frame(maxWidth: .infinity, minHeight: 60)
            .background(.primaryButton, in: .capsule)
        }
        .buttonStyle(.plain)
    }
}

#Preview("Light") {
    VoiceEntryBarView {}
        .padding()
        .background(Color.systemBackground)
}

#Preview("Dark") {
    VoiceEntryBarView {}
        .padding()
        .background(Color.systemBackground)
        .preferredColorScheme(.dark)
}
