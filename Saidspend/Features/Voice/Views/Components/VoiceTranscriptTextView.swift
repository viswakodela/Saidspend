import MobileDesignSystem
import SwiftUI

/// What was said, in large text, kept to about four lines. A longer transcript
/// loses its first lines, so the latest words stay in view.
struct VoiceTranscriptTextView: View {
    let text: AttributedString

    // Four lines of the transcript. A longer one is clipped from the top, so the
    // latest words stay in view while the sheet keeps its size.
    @ScaledMetric(relativeTo: .title) private var maxHeight: CGFloat = 136

    var body: some View {
        Text(text)
            .textStyle(.title1())
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, maxHeight: maxHeight, alignment: .bottomLeading)
            .fixedSize(horizontal: false, vertical: true)
            .clipped()
    }
}

#Preview("Light") {
    VoiceTranscriptTextView(text: "Spent forty-two fifty on dinner at Sakura Sushi on Tuesday")
        .padding()
}

#Preview("Dark") {
    VoiceTranscriptTextView(text: "Spent forty-two fifty on dinner at Sakura Sushi on Tuesday")
        .padding()
        .preferredColorScheme(.dark)
}
