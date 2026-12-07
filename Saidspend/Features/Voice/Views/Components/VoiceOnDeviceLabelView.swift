import MobileDesignSystem
import SwiftUI

/// The small "On-device" lock label at the bottom of the voice sheet, a reminder
/// that speech never leaves the phone.
struct VoiceOnDeviceLabelView: View {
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
    VoiceOnDeviceLabelView()
        .padding()
}

#Preview("Dark") {
    VoiceOnDeviceLabelView()
        .padding()
        .preferredColorScheme(.dark)
}
