#if DEBUG
import OSLog

nonisolated private let voiceLog: Logger = Logger(subsystem: "Saidspend", category: "Voice")
#endif

/// Debug builds trace each voice step in Xcode's console: filter it by "[voice]". Listening
/// steps are numbered as on the voice diagram. Release builds log nothing, and don't even
/// build the message, because `@autoclosure` only runs it when it's used.
public nonisolated func logVoice(_ message: @autoclosure () -> String) {
    #if DEBUG
    let text: String = message()
    voiceLog.debug("[voice] \(text, privacy: .public)")
    #endif
}
