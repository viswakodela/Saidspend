@testable import Saidspend

/// Stands in for the mic in tests. It sends its updates instantly, counts its calls,
/// and can fail to start.
final class FakeSpeechTranscriber: SpeechTranscriber {
    private(set) var startCallCount: Int = 0
    private(set) var stopCallCount: Int = 0

    private let updates: [TranscriberUpdate]
    private let startError: ListeningError?
    // True to end the stream after the last update, like a call cutting in.
    private let endsAfterUpdates: Bool

    // The sending end of the stream `start()` returned. `yield(_:)` on it sends an item
    // to whoever is reading the stream; `finish()` ends the stream, which ends their loop.
    private var continuation: AsyncStream<TranscriberUpdate>.Continuation?
    private var startWaiters: [CheckedContinuation<Void, Never>] = []

    init(
        updates: [TranscriberUpdate] = [],
        startError: ListeningError? = nil,
        endsAfterUpdates: Bool = false
    ) {
        self.updates = updates
        self.startError = startError
        self.endsAfterUpdates = endsAfterUpdates
    }

    func start() async throws(ListeningError) -> AsyncStream<TranscriberUpdate> {
        startCallCount += 1
        for waiter in startWaiters {
            waiter.resume()
        }
        startWaiters = []
        if let startError {
            throw startError
        }
        // `makeStream` gives two ends of one pipe: `stream` goes back to the caller to read,
        // and `continuation` stays here to send updates into it. The continuation is kept
        // so `stop()` can end the stream later.
        let (stream, continuation) = AsyncStream.makeStream(of: TranscriberUpdate.self)
        self.continuation = continuation
        // Sent before the stream is even returned. The stream holds them until the caller
        // reads, so the caller's loop gets all of them straight away and no test waits.
        for update in updates {
            continuation.yield(update)
        }
        if endsAfterUpdates {
            continuation.finish()
        }
        return stream
    }

    /// Returns once `start()` has been called, so a test can act while listening is
    /// running without waiting on time.
    func waitUntilStarted() async {
        guard startCallCount == 0 else {
            return
        }
        // Not a stream: `withCheckedContinuation` pauses this call until someone calls
        // `resume()` on the continuation it hands over. `start()` does that, once.
        await withCheckedContinuation { continuation in
            startWaiters.append(continuation)
        }
    }

    func stop() async {
        stopCallCount += 1
        // Ends the stream: the caller's `for await` loop finishes after any items still waiting.
        continuation?.finish()
        continuation = nil
    }
}
