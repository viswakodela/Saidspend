import Accelerate
import AVFAudio
import Foundation

/// Turns a chunk of the mic's sound into a waveform level, from 0 (a quiet room) to 1 (loud speech).
///
/// Loudness is measured in decibels, where 0 is the loudest the mic can record and quieter sound
/// is below it. The range between `quietest` and `loudest` is spread evenly over 0 to 1. For
/// example, -32.5 dB is halfway, so it gives 0.5.
nonisolated enum SoundLevel {
    // A quiet room is about here. Raise it if silence shows tall bars.
    private static let quietest: Double = -50

    // Speech close to the phone peaks about here. Lower it if normal speech shows short bars.
    private static let loudest: Double = -15

    static func level(of buffer: AVAudioPCMBuffer) -> Double {
        // Only decimal sound has `floatChannelData`, and that's what the mic records.
        guard buffer.frameLength > 0, let firstChannel = buffer.floatChannelData?[0] else {
            return 0
        }
        let samples: UnsafeBufferPointer<Float> = UnsafeBufferPointer(
            start: firstChannel,
            count: Int(buffer.frameLength)
        )
        // Samples swing above and below zero, so a plain average would always be near zero.
        let averageLoudness: Double = Double(vDSP.rootMeanSquare(samples))
        guard averageLoudness > 0 else {
            return 0
        }
        let decibels: Double = 20 * log10(averageLoudness)
        let level: Double = (decibels - quietest) / (loudest - quietest)
        return min(max(level, 0), 1)
    }
}
