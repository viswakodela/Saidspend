public protocol StoreChanges: Sendable {
    func changes() -> AsyncStream<StoreChange>
}

public enum StoreChange: Sendable, Hashable {
    case expenses
    case categories
}
