import MobileDesignSystem
import SwiftUI

// The "Tap to say an expense" capsule from the Home artboard: a primary
// button colour bar with the accent-gradient mic circle at its start. Dimmed but still
// tappable while voice isn't ready, because tapping it explains why.
// Collapsed, only the mic circle is left, in a round button of the same height.
struct VoiceEntryBarView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var isReady: Bool = true
    var isCollapsed: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: "mic")
                    .textStyle(.subheadline(color: .onAccent))
                    .frame(width: 36, height: 36)
                    .background(.accentGradient, in: .circle)
                    .accessibilityHidden(true)
                if !isCollapsed {
                    Text(.homeSayExpense)
                        .textStyle(.subheadline(color: .onPrimaryButton, lineLimit: 1))
                        .textCase(.uppercase)
                        .transition(labelTransition)
                    Spacer(minLength: 0)
                }
            }
            .padding(.leading, 12)
            .padding(.trailing, isCollapsed ? 12 : 18)
            .frame(maxWidth: isCollapsed ? nil : .infinity, minHeight: 60)
            .background(.primaryButton, in: .capsule)
            .clipShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(.homeSayExpense))
        .opacity(isReady ? 1 : 0.5)
        // Keeps the list from showing through the dimmed bar.
        .background(Color.systemBackground, in: .capsule)
        .accessibilityValue(isReady ? "" : String(localized: .homeSayExpenseNotReady))
    }

    // MARK: - Pieces

    // The label is gone before the bar gets too narrow for it, and comes back once there's room.
    private var labelTransition: AnyTransition {
        guard !reduceMotion else {
            return .identity
        }
        return .asymmetric(
            insertion: .opacity.animation(.easeIn(duration: 0.2).delay(0.15)),
            removal: .opacity.animation(.easeOut(duration: 0.1))
        )
    }
}

#Preview("Light") {
    VoiceEntryBarView {}
        .padding()
        .background(Color.systemBackground)
}

#Preview("Not ready") {
    VoiceEntryBarView(isReady: false) {}
        .padding()
        .background(Color.systemBackground)
}

#Preview("Collapsed") {
    VoiceEntryBarView(isCollapsed: true) {}
        .padding()
        .background(Color.systemBackground)
}

#Preview("Dark") {
    VoiceEntryBarView {}
        .padding()
        .background(Color.systemBackground)
        .preferredColorScheme(.dark)
}
