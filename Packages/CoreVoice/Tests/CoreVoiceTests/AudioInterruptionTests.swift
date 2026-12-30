import AVFAudio
import Foundation
import SaidspendTestSupport
import Testing
@testable import CoreVoice

@Suite("Audio interruption", .tags(.voice))
struct AudioInterruptionTests {
    // MARK: - Calls, Siri and alarms

    @Test
    func interruption_counts_whenItBegins() {
        // When
        let sut: Bool = makeSUT(interruptionType: .began)

        // Then
        #expect(sut)
    }

    @Test
    func interruption_doesntCount_whenItEnds() {
        // When
        let sut: Bool = makeSUT(interruptionType: .ended)

        // Then
        #expect(!sut)
    }

    // MARK: - Headphones

    @Test(arguments: [
        AVAudioSession.RouteChangeReason.newDeviceAvailable,
        AVAudioSession.RouteChangeReason.oldDeviceUnavailable,
    ])
    func routeChange_counts_whenADeviceComesOrGoes(reason: AVAudioSession.RouteChangeReason) {
        // When
        let sut: Bool = makeSUT(routeChangeReason: reason)

        // Then
        #expect(sut)
    }

    @Test
    func routeChange_doesntCount_whenTheAppTurnsTheMicOn() {
        // When
        let sut: Bool = makeSUT(routeChangeReason: .categoryChange)

        // Then
        #expect(!sut)
    }

    // MARK: - Helpers

    private func makeSUT(interruptionType: AVAudioSession.InterruptionType) -> Bool {
        AudioInterruption.hasStarted(
            in: Notification(
                name: AVAudioSession.interruptionNotification,
                object: nil,
                userInfo: [AVAudioSessionInterruptionTypeKey: interruptionType.rawValue]
            )
        )
    }

    private func makeSUT(routeChangeReason: AVAudioSession.RouteChangeReason) -> Bool {
        AudioInterruption.hasStarted(
            in: Notification(
                name: AVAudioSession.routeChangeNotification,
                object: nil,
                userInfo: [AVAudioSessionRouteChangeReasonKey: routeChangeReason.rawValue]
            )
        )
    }
}
