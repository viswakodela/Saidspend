import MobileDesignSystem
import SwiftUI

struct VoiceView: View {
    let onTypeInstead: () -> Void

    @Environment(Repositories.self) private var repositories

    var body: some View {
        // Until the real transcriber (#35) and parser (#36) exist, debug builds play a
        // scripted demo and release builds, which hide the mic, get stand-ins.
        #if DEBUG
        VoiceContentView(
            repositories: repositories,
            transcriber: DemoSpeechTranscriber(),
            parser: DemoExpenseParser(),
            onTypeInstead: onTypeInstead
        )
        #else
        VoiceContentView(
            repositories: repositories,
            onTypeInstead: onTypeInstead
        )
        #endif
    }
}

#Preview("Light") {
    PreviewStoreView {
        Color.systemBackground
            .bottomSheet(isPresented: .constant(true), height: .content) {
                VoiceView(onTypeInstead: {})
            }
    }
}

#Preview("Dark") {
    PreviewStoreView {
        Color.systemBackground
            .bottomSheet(isPresented: .constant(true), height: .content) {
                VoiceView(onTypeInstead: {})
            }
    }
    .preferredColorScheme(.dark)
}
