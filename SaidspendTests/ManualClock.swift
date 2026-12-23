import Foundation
import os

/// A clock that only moves when a test calls `advance(by:)`, so time limits are tested
/// without waiting for them.
///
/// A timer starts in its own task, so a test first waits for `waitForSleeps(_:)`, which
/// returns once that many sleeps have been asked for since the clock was made. Then it moves
/// the time. The lock keeps the state safe because `sleep` can be cancelled from any thread.
/// `Swift.Duration` is written out because `Clock` has a `Duration` of its own.
nonisolated final class ManualClock: Clock {
    nonisolated struct Instant: InstantProtocol {
        let offset: Swift.Duration

        func advanced(by duration: Swift.Duration) -> Instant {
            Instant(offset: offset + duration)
        }

        func duration(to other: Instant) -> Swift.Duration {
            other.offset - offset
        }

        static func < (
            left: Instant,
            right: Instant
        ) -> Bool {
            left.offset < right.offset
        }
    }

    private nonisolated struct Sleeper: Sendable {
        let deadline: Instant
        let continuation: CheckedContinuation<Void, any Error>
    }

    private nonisolated struct SleepWaiter: Sendable {
        let count: Int
        let continuation: CheckedContinuation<Void, Never>
    }

    private nonisolated struct State: Sendable {
        var now: Instant = Instant(offset: .zero)
        var sleepCount: Int = 0
        var sleepers: [UUID: Sleeper] = [:]
        var sleepWaiters: [SleepWaiter] = []
    }

    private let state: OSAllocatedUnfairLock<State> = OSAllocatedUnfairLock(initialState: State())

    var now: Instant {
        state.withLock { state in
            state.now
        }
    }

    var minimumResolution: Swift.Duration {
        .zero
    }

    /// When each running timer ends, counted from the clock's start, soonest first.
    var pendingDeadlines: [Swift.Duration] {
        state.withLock { state in
            state.sleepers.values.map(\.deadline.offset).sorted()
        }
    }

    func sleep(
        until deadline: Instant,
        tolerance: Swift.Duration?
    ) async throws {
        let id: UUID = UUID()
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
                add(
                    Sleeper(
                        deadline: deadline,
                        continuation: continuation
                    ),
                    id: id
                )
            }
        } onCancel: {
            let sleeper: Sleeper? = state.withLock { state in
                state.sleepers.removeValue(forKey: id)
            }
            sleeper?.continuation.resume(throwing: CancellationError())
        }
    }

    /// Moves the time on and ends every sleep that is due.
    func advance(by duration: Swift.Duration) {
        let dueSleepers: [Sleeper] = state.withLock { state in
            let now: Instant = state.now.advanced(by: duration)
            state.now = now
            let due: [UUID: Sleeper] = state.sleepers.filter { $0.value.deadline <= now }
            for id in due.keys {
                state.sleepers.removeValue(forKey: id)
            }
            return due.values.sorted { $0.deadline < $1.deadline }
        }
        for sleeper in dueSleepers {
            sleeper.continuation.resume()
        }
    }

    /// Waits until `count` sleeps have been asked for in total, cancelled ones included.
    func waitForSleeps(_ count: Int) async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            let isAlreadyThere: Bool = state.withLock { state in
                guard state.sleepCount < count else {
                    return true
                }
                state.sleepWaiters.append(
                    SleepWaiter(
                        count: count,
                        continuation: continuation
                    )
                )
                return false
            }
            if isAlreadyThere {
                continuation.resume()
            }
        }
    }

    // MARK: - Helpers

    private func add(
        _ sleeper: Sleeper,
        id: UUID
    ) {
        // Checked inside the lock: a task cancelled before this never reaches `sleepers`, and
        // one cancelled after it is removed by `onCancel`.
        let (isCancelled, readyWaiters): (Bool, [SleepWaiter]) = state.withLock { state in
            let isCancelled: Bool = Task.isCancelled
            if !isCancelled {
                state.sleepers[id] = sleeper
            }
            state.sleepCount += 1
            let sleepCount: Int = state.sleepCount
            let ready: [SleepWaiter] = state.sleepWaiters.filter { $0.count <= sleepCount }
            state.sleepWaiters.removeAll { $0.count <= sleepCount }
            return (isCancelled, ready)
        }
        if isCancelled {
            sleeper.continuation.resume(throwing: CancellationError())
        }
        for waiter in readyWaiters {
            waiter.continuation.resume()
        }
    }
}
