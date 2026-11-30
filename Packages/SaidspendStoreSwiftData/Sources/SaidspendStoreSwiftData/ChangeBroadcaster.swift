import os
import SaidspendRepository

// Tells every listener when the store's data changes.
//
// Each screen that wants updates calls `stream()` and gets its own
// `AsyncStream`, which it reads with `for await change in stream { ... }`.
// An AsyncStream is a sequence of values that arrive over time: the screen's
// loop waits until the next value comes, so no polling is needed. The
// stream's `continuation` is the sending end. `send(_:)` pushes a change
// into every listener's continuation, and when a screen goes away its loop
// ends and `onTermination` removes its continuation.
//
// Screens can start and stop listening from any thread while the store is
// sending, so the list of continuations is guarded by `OSAllocatedUnfairLock`.
// The lock lets only one thread read or change the list at a time; `withLock`
// runs a closure while holding it. It's a small, fast lock from Apple's `os`
// framework, and it makes this class safe to share across actors (`Sendable`).
final class ChangeBroadcaster: Sendable {
    private struct Listeners {
        var nextID: UInt64 = 0
        var continuations: [UInt64: AsyncStream<StoreChange>.Continuation] = [:]
    }

    private let listeners: OSAllocatedUnfairLock<Listeners> = OSAllocatedUnfairLock(initialState: Listeners())

    func stream() -> AsyncStream<StoreChange> {
        let (stream, continuation): (AsyncStream<StoreChange>, AsyncStream<StoreChange>.Continuation) = AsyncStream<StoreChange>.makeStream(bufferingPolicy: .bufferingNewest(16))
        let id: UInt64 = listeners.withLock { listeners in
            listeners.nextID += 1
            listeners.continuations[listeners.nextID] = continuation
            return listeners.nextID
        }
        continuation.onTermination = { [listeners] _ in
            listeners.withLock { _ = $0.continuations.removeValue(forKey: id) }
        }
        return stream
    }

    func send(_ change: StoreChange) {
        let continuations: [AsyncStream<StoreChange>.Continuation] = listeners.withLock { Array($0.continuations.values) }
        for continuation in continuations {
            continuation.yield(change)
        }
    }
}
