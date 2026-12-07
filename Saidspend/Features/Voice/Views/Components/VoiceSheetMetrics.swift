import CoreGraphics

/// Sizes shared by the voice sheet's steps.
enum VoiceSheetMetrics {
    // With the sheet's own top inset and the home indicator, this makes the
    // sheet as tall as the ListeningSheet artboard (452 pt on an 844 pt screen).
    // Listening and Understanding share it, so the sheet doesn't jump between them.
    static let stepMinHeight: CGFloat = 390
}
