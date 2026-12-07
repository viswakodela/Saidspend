import MobileDesignSystem
import SwiftUI

struct VoiceContentView: View {
    @State private var viewModel: VoiceViewModel

    private let onTypeInstead: () -> Void

    init(
        repositories: Repositories,
        step: ListeningStep = .listening,
        onTypeInstead: @escaping () -> Void
    ) {
        self.onTypeInstead = onTypeInstead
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
                ListeningStepView(
                    viewModel: viewModel,
                    onTypeInstead: onTypeInstead
                )
            case .understanding:
                UnderstandingStepView(viewModel: viewModel)
            case .confirm:
                HeardExpenseConfirmView(viewModel: viewModel)
            case .notUnderstood:
                NotUnderstoodStepView(
                    viewModel: viewModel,
                    onTypeInstead: onTypeInstead
                )
            case .error:
                stepPlaceholder(.voiceErrorTitle)
            }
        }
        .animation(.default, value: viewModel.step)
    }

    // MARK: - Pieces

    // Same height as the Listening step, so the sheet doesn't jump until a step is built.
    private func stepPlaceholder(_ title: LocalizedStringResource) -> some View {
        Text(title)
            .textStyle(.caption2())
            .frame(maxWidth: .infinity, minHeight: ListeningStepView.minHeight, alignment: .topLeading)
    }
}

#if DEBUG
private struct VoiceStepPreviewView: View {
    let step: ListeningStep

    @Environment(Repositories.self) private var repositories

    var body: some View {
        Color.systemBackground
            .bottomSheet(isPresented: .constant(true), height: .content) {
                VoiceContentView(
                    repositories: repositories,
                    step: step,
                    onTypeInstead: {}
                )
            }
    }
}
#endif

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
