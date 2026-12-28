// Tells screens when stored data changes. Each call to `changes()` returns a
// new stream for one listener. After every save the store sends one value
// into every stream: the set of kinds that save changed. A screen reads it
// with `for await changed in stream { ... }`, and the loop sleeps until the
// next save. The stream ends when the screen's task is cancelled.
public protocol StoreChanges: Sendable {
    func changes() async -> AsyncStream<Set<StoreChange>>
}

public enum StoreChange: Sendable, Hashable {
    case expenses
    case categories
    case repeatingExpenses
}
