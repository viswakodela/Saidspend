#if DEBUG
import Foundation

/// Plays "Spent forty-two fifty on dinner at Sakura Sushi on Tuesday" a word at a time,
/// with the mic levels moving, instead of listening. Debug builds use it until the real
/// transcriber exists (#35). It keeps "listening" until Stop.
final class DemoSpeechTranscriber: SpeechTranscriber {
    private static let sentence: String = "Spent forty-two fifty on dinner at Sakura Sushi on Tuesday"
    private static let delay: Duration = .milliseconds(110)

    // The sending end of the stream `start()` returned. `yield(_:)` on it sends an item
    // to whoever is reading the stream; `finish()` ends the stream, which ends their loop.
    private var continuation: AsyncStream<TranscriberUpdate>.Continuation?

    func start() async throws(ListeningError) -> AsyncStream<TranscriberUpdate> {
        // `makeStream` gives two ends of one pipe: `stream` goes back to the caller to read,
        // and `continuation` stays here to send updates into it.
        let (stream, continuation) = AsyncStream.makeStream(of: TranscriberUpdate.self)
        self.continuation = continuation
        // `Task { … }` starts running the moment it's created; nothing has to call it.
        // It holds its own copy of `continuation`, so it can keep sending after `start()`
        // has returned the stream.
        let player: Task<Void, Never> = Task { [updates = Self.updates()] in
            for update in updates {
                do {
                    try await Task.sleep(for: Self.delay)
                } catch {
                    // Sleep throws when the task is cancelled: stop sending.
                    return
                }
                continuation.yield(update)
            }
        }
        // Runs when the stream ends for any reason (`stop()`, or the reader going away,
        // such as the sheet closing). Cancelling the player makes its sleep throw, so it exits.
        continuation.onTermination = { _ in
            player.cancel()
        }
        return stream
    }

    func stop() async {
        continuation?.finish()
        continuation = nil
    }

    // MARK: - Helpers

    // For each word: three mic levels, then the transcript with that word still being said.
    private static func updates() -> [TranscriberUpdate] {
        let words: [String] = sentence.split(separator: " ").map(String.init)
        var updates: [TranscriberUpdate] = []
        for index in words.indices {
            for level in WaveformView.previewLevels.shuffled().prefix(3) {
                updates.append(.audioLevel(level))
            }
            updates.append(.transcript(Transcript(
                settledText: words[..<index].joined(separator: " "),
                inProgressText: words[index]
            )))
        }
        updates.append(.transcript(Transcript(settledText: sentence, inProgressText: "")))
        return updates
    }
}
#endif
