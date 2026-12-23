import Observation

// Waits until `condition` is true, waking each time the view model's observed
// state changes, so the test never sleeps or polls.
@MainActor
func waitForChange(until condition: @escaping @MainActor () -> Bool) async {
    while !condition() {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            withObservationTracking {
                _ = condition()
            } onChange: {
                continuation.resume()
            }
        }
    }
}
