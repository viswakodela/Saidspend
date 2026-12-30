import AVFAudio
import SaidspendTestSupport
import Testing
@testable import CoreVoice

@Suite("Sound level", .tags(.voice))
struct SoundLevelTests {
    @Test
    func level_isZero_whenThereIsNoSound() throws {
        // When
        let sut: Double = try makeSUT(samples: [0, 0, 0, 0])

        // Then
        #expect(sut == 0)
    }

    @Test
    func level_isZero_whenTheChunkIsEmpty() throws {
        // When
        let sut: Double = try makeSUT(samples: [])

        // Then
        #expect(sut == 0)
    }

    @Test
    func level_isZero_inAQuietRoom() throws {
        // When: about -60 dB.
        let sut: Double = try makeSUT(samples: [0.001, -0.001, 0.001, -0.001])

        // Then
        #expect(sut == 0)
    }

    @Test
    func level_isHalf_midwayBetweenQuietAndLoud() throws {
        // When: about -32.5 dB.
        let sut: Double = try makeSUT(samples: [0.0237, -0.0237, 0.0237, -0.0237])

        // Then
        #expect(abs(sut - 0.5) < 0.01)
    }

    @Test
    func level_staysAtOne_whenTheSoundIsVeryLoud() throws {
        // When
        let sut: Double = try makeSUT(samples: [1, -1, 1, -1])

        // Then
        #expect(sut == 1)
    }

    // MARK: - Helpers

    private func makeSUT(samples: [Float]) throws -> Double {
        let format: AVAudioFormat = try #require(
            AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 1)
        )
        let buffer: AVAudioPCMBuffer = try #require(
            AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 16)
        )
        buffer.frameLength = AVAudioFrameCount(samples.count)
        let channel: UnsafeMutablePointer<Float> = try #require(buffer.floatChannelData?[0])
        for (index, sample) in samples.enumerated() {
            channel[index] = sample
        }
        return SoundLevel.level(of: buffer)
    }
}
