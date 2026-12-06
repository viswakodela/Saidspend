import MobileDesignSystem
import SwiftUI

struct VoiceView: View {
    @Environment(Repositories.self) private var repositories

    var body: some View {
        VoiceContentView(repositories: repositories)
    }
}

#Preview("Light") {
    PreviewStoreView {
        Color.systemBackground
            .bottomSheet(isPresented: .constant(true), height: .content) {
                VoiceView()
            }
    }
}

#Preview("Dark") {
    PreviewStoreView {
        Color.systemBackground
            .bottomSheet(isPresented: .constant(true), height: .content) {
                VoiceView()
            }
    }
    .preferredColorScheme(.dark)
}
