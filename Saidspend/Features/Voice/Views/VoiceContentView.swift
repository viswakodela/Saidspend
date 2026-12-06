import MobileDesignSystem
import SwiftUI

struct VoiceContentView: View {
    @State private var viewModel: VoiceViewModel

    init(
        repositories: Repositories,
        step: VoiceStep = .listening
    ) {
        _viewModel = State(
            initialValue: VoiceViewModel(
                repositories: repositories,
                step: step
            )
        )
    }

    var body: some View {
        Group {
            switch viewModel.step {
            case .listening:
                stepPlaceholder(.voiceListeningTitle)
            case .understanding:
                stepPlaceholder(.voiceUnderstandingTitle)
            case .confirm:
                stepPlaceholder(.voiceConfirmTitle)
            case .notUnderstood:
                stepPlaceholder(.voiceNotUnderstoodTitle)
            case .error:
                stepPlaceholder(.voiceErrorTitle)
            }
        }
        .animation(.default, value: viewModel.step)
    }

    // MARK: - Pieces

    // 404 matches the Listening artboard's height.
    private func stepPlaceholder(_ title: LocalizedStringResource) -> some View {
        Text(title)
            .textStyle(.caption2())
            .frame(maxWidth: .infinity, minHeight: 404, alignment: .topLeading)
    }
}

#if DEBUG
private struct VoiceStepPreviewView: View {
    let step: VoiceStep

    @Environment(Repositories.self) private var repositories

    var body: some View {
        Color.systemBackground
            .bottomSheet(isPresented: .constant(true), height: .content) {
                VoiceContentView(
                    repositories: repositories,
                    step: step
                )
            }
    }
}
#endif

#Preview("Understanding") {
    PreviewStoreView {
        VoiceStepPreviewView(step: .understanding)
    }
}

#Preview("Confirm") {
    PreviewStoreView {
        VoiceStepPreviewView(step: .confirm)
    }
}

#Preview("Didn't catch that") {
    PreviewStoreView {
        VoiceStepPreviewView(step: .notUnderstood)
    }
}

#Preview("Error") {
    PreviewStoreView {
        VoiceStepPreviewView(step: .error)
    }
}
