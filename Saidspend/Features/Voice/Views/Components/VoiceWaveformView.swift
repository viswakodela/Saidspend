import MobileDesignSystem
import SwiftUI

struct VoiceWaveformView: View {
    let levels: [Double]

    private static let barCount: Int = 40
    private static let height: CGFloat = 48
    private static let silentBarHeight: CGFloat = 5

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(barLevels.enumerated()), id: \.offset) { _, level in
                bar(level: level)
            }
        }
        .frame(height: Self.height)
        .accessibilityHidden(true)
    }

    // The latest levels, with silent bars after them until the row is full.
    private var barLevels: [Double] {
        let latest: [Double] = Array(levels.suffix(Self.barCount))
        let silence: [Double] = Array(repeating: 0, count: Self.barCount - latest.count)
        return latest + silence
    }

    @ViewBuilder
    private func bar(level: Double) -> some View {
        let barHeight: CGFloat = max(Self.silentBarHeight, Self.height * min(level, 1))
        let shape: RoundedRectangle = RoundedRectangle(cornerRadius: 3)
        if barHeight > Self.silentBarHeight {
            shape
                .fill(.accentGradient)
                .frame(maxWidth: .infinity)
                .frame(height: barHeight)
        } else {
            shape
                .fill(.waveformInactive)
                .frame(maxWidth: .infinity)
                .frame(height: barHeight)
        }
    }
}

#if DEBUG
extension VoiceWaveformView {
    // The bar heights from the ListeningSheet artboard, as 0–1 levels.
    static let previewLevels: [Double] = [
        8, 14, 22, 32, 18, 40, 46, 28, 18, 36, 48, 42, 24, 12, 26, 44, 48, 36, 20, 32, 42, 24, 16, 10, 20, 30, 22, 14, 10,
    ].map { $0 / 48 }
}
#endif

#Preview("Light") {
    VoiceWaveformView(levels: VoiceWaveformView.previewLevels)
        .padding()
        .background(Color.systemBackground)
}

#Preview("Dark") {
    VoiceWaveformView(levels: VoiceWaveformView.previewLevels)
        .padding()
        .background(Color.systemBackground)
        .preferredColorScheme(.dark)
}

#Preview("Silence") {
    VoiceWaveformView(levels: [])
        .padding()
        .background(Color.systemBackground)
}
