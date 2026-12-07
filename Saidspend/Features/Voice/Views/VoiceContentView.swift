import MobileDesignSystem
import SwiftUI

struct VoiceContentView: View {
    @State private var viewModel: VoiceViewModel

    private let onTypeInstead: () -> Void

    init(
        repositories: Repositories,
        transcriber: any SpeechTranscriber = NotReadySpeechTranscriber(),
        parser: any ExpenseParser = NotReadyExpenseParser(),
        step: ListeningStep = .listening,
        onTypeInstead: @escaping () -> Void
    ) {
        self.onTypeInstead = onTypeInstead
        _viewModel = State(
            initialValue: VoiceViewModel(
                repositories: repositories,
                transcriber: transcriber,
                parser: parser,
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
            case .error(let error):
                ErrorStepView(
                    error: error,
                    onTypeInstead: onTypeInstead
                )
            }
        }
        .animation(.default, value: viewModel.step)
        .task(id: viewModel.step) {
            await viewModel.onStepAppear()
        }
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
        VoiceStepPreviewView(step: .error(.microphoneOff))
    }
}
