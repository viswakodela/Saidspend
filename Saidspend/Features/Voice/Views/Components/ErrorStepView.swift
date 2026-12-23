import MobileDesignSystem
import SwiftUI
import UIKit

/// The voice sheet's step when it can't listen. For example: the microphone isn't allowed
/// ("Microphone is off" with Open Settings), it's blocked by Screen Time (typing only),
/// or Apple Intelligence is still downloading ("Voice is getting ready").
struct ErrorStepView: View {
    let error: ListeningError
    let onTypeInstead: () -> Void

    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            icon
            Text(title)
                .textStyle(.largeTitle())
                .accessibilityAddTraits(.isHeader)
                .padding(.top, 28)
            Text(message)
                .textStyle(.callout(color: .secondaryLabel))
                .padding(.top, 14)
            card
                .padding(.top, 22)
            buttons
                .padding(.top, 28)
        }
        .padding(.horizontal, 6)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Pieces

    private var icon: some View {
        Image(systemName: error == .notReady ? "sparkles" : "mic.slash")
            .textStyle(.largeTitle(color: .elevatedBackground))
            .frame(width: 88, height: 88)
            .background(.label, in: .rect(cornerRadius: 26))
            .accessibilityHidden(true)
    }

    private var title: LocalizedStringResource {
        error == .notReady ? .voiceErrorNotReadyTitle : .voiceErrorMicrophoneOffTitle
    }

    private var message: LocalizedStringResource {
        switch error {
        case .microphoneOff:
            .voiceErrorMicrophoneOffMessage
        case .microphoneBlocked:
            .voiceErrorMicrophoneBlockedMessage
        case .notReady:
            .voiceErrorNotReadyMessage
        }
    }

    @ViewBuilder
    private var card: some View {
        CardBase(style: .standard, cornerRadius: 18) {
            if error == .notReady {
                VStack(alignment: .leading, spacing: 10) {
                    Text(.voiceErrorAppleIntelligence)
                        .textStyle(.subheadline())
                    Text(.voiceErrorTurnOnHint)
                        .textStyle(.footnote(color: .secondaryLabel))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
            } else {
                VStack(spacing: 0) {
                    permissionRow(.voiceErrorMicrophone)
                    Rectangle()
                        .fill(.opaqueSeparator)
                        .frame(height: 1)
                    permissionRow(.voiceErrorSpeechRecognition)
                }
                .padding(.horizontal, 14)
            }
        }
    }

    private func permissionRow(_ name: LocalizedStringResource) -> some View {
        HStack {
            Text(name)
                .textStyle(.subheadline())
            Spacer(minLength: 8)
            Text(.voiceErrorOff)
                .textStyle(.caption2())
        }
        .frame(minHeight: 50)
        .accessibilityElement(children: .combine)
    }

    // Open Settings leads where it can fix the problem, and is left out when it can't.
    @ViewBuilder
    private var buttons: some View {
        VStack(spacing: 8) {
            switch error {
            case .microphoneOff:
                PrimaryButton(String(localized: .voiceErrorOpenSettings)) {
                    openSettings()
                }
                typeInsteadGlassButton
            case .microphoneBlocked:
                PrimaryButton(String(localized: .voiceErrorTypeInstead)) {
                    onTypeInstead()
                }
            case .notReady:
                PrimaryButton(String(localized: .voiceErrorTypeInstead)) {
                    onTypeInstead()
                }
                GlassButton(String(localized: .voiceErrorOpenSettings), size: .large, fillsWidth: true) {
                    openSettings()
                }
            }
        }
    }

    private var typeInsteadGlassButton: some View {
        GlassButton(String(localized: .voiceErrorTypeInstead), size: .large, fillsWidth: true) {
            onTypeInstead()
        }
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else {
            return
        }
        openURL(url)
    }
}

#if DEBUG
#Preview("Microphone off") {
    PreviewStoreView {
        Color.systemBackground
            .bottomSheet(isPresented: .constant(true), height: .content) {
                ErrorStepView(error: .microphoneOff, onTypeInstead: {})
            }
    }
}

#Preview("Microphone off, dark") {
    PreviewStoreView {
        Color.systemBackground
            .bottomSheet(isPresented: .constant(true), height: .content) {
                ErrorStepView(error: .microphoneOff, onTypeInstead: {})
            }
    }
    .preferredColorScheme(.dark)
}

#Preview("Microphone blocked") {
    PreviewStoreView {
        Color.systemBackground
            .bottomSheet(isPresented: .constant(true), height: .content) {
                ErrorStepView(error: .microphoneBlocked, onTypeInstead: {})
            }
    }
}

#Preview("Not ready") {
    PreviewStoreView {
        Color.systemBackground
            .bottomSheet(isPresented: .constant(true), height: .content) {
                ErrorStepView(error: .notReady, onTypeInstead: {})
            }
    }
}
#endif
