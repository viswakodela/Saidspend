import CoreVoice
@testable import Saidspend

/// Stands in for the mic: the test sends what is heard. Events sent before the view model
/// starts listening wait in line.
@MainActor
final class FakeSpeechListener: SpeechListening {
    private let stream: AsyncThrowingStream<ListeningEvent, any Error>
    private let continuation: AsyncThrowingStream<ListeningEvent, any Error>.Continuation

    init() {
        (stream, continuation) = AsyncThrowingStream.makeStream(
            of: ListeningEvent.self,
            throwing: (any Error).self
        )
    }

    func events() -> AsyncThrowingStream<ListeningEvent, any Error> {
        stream
    }

    func send(_ event: ListeningEvent) {
        continuation.yield(event)
    }

    /// Hears `words`, still in progress.
    func hear(_ words: String) {
        send(
            .heard(
                Transcript(
                    settledText: "",
                    inProgressText: words
                )
            )
        )
    }

    /// Ends listening, with `error` when it failed.
    func finish(throwing error: (any Error)? = nil) {
        continuation.finish(throwing: error)
    }
}
