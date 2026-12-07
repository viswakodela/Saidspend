import MobileDesignSystem
import SwiftUI

/// The small "On-device" badge with a lock at the bottom of the voice sheet, a reminder
/// that speech never leaves the phone.
struct OnDeviceBadgeView: View {
    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "lock")
                .accessibilityHidden(true)
            Text(.voiceOnDevice)
        }
        .textStyle(.caption2(color: .secondaryLabel, lineLimit: 1))
    }
}

#Preview("Light") {
    OnDeviceBadgeView()
        .padding()
}

#Preview("Dark") {
    OnDeviceBadgeView()
        .padding()
        .preferredColorScheme(.dark)
}
