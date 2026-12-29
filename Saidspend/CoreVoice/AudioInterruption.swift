import AVFAudio
import Foundation

/// Tells which of iOS's audio notifications mean the mic was taken away while listening.
///
/// For example, a call starting or headphones being unplugged does. The end of a call doesn't,
/// and neither does the route change iOS reports when the app itself turns the mic on.
nonisolated enum AudioInterruption {
    static let notificationNames: [Notification.Name] = [
        AVAudioSession.interruptionNotification,
        AVAudioSession.routeChangeNotification,
    ]

    static func hasStarted(in notification: Notification) -> Bool {
        switch notification.name {
        case AVAudioSession.interruptionNotification:
            let type: UInt? = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            return type == AVAudioSession.InterruptionType.began.rawValue
        case AVAudioSession.routeChangeNotification:
            let reason: UInt? = notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
            return reason == AVAudioSession.RouteChangeReason.newDeviceAvailable.rawValue
                || reason == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue
        default:
            return false
        }
    }
}
