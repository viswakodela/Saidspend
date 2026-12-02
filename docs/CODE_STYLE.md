# Saidspend — code style

How Swift is written in this project, line by line. How screens and view models are structured is in [CODE_PATTERNS.md](CODE_PATTERNS.md); how tests are written is in [TESTING.md](TESTING.md). These rules apply to app code, packages and tests alike.

## Formatting

- Bodies never share a line with their declaration or condition. Computed properties, functions, `if`, `guard … else`, `for` and `do` / `catch` blocks always open `{` and put the body on the next line:
  ```swift
  static var schemas: [any VersionedSchema.Type] {
      [SchemaV1.self]
  }

  guard let entity else {
      throw RepositoryError.notFound
  }
  ```
- A call or declaration with 3 or more parameters puts each one on its own line, indented, with the closing `)` on its own line:
  ```swift
  self.init(
      id: entity.id,
      name: entity.name,
      symbolName: entity.symbolName
  )
  ```
- Short single-expression closures passed as an argument can stay inline, for example `.filter { $0.isBuiltIn }` or `.map(\.name)`. So can short unlabeled values such as `day(2026, 11, 3)` or `Schema.Version(1, 0, 0)`.
- Long array literals put one element per line.

## Types, optionals and `self`

- Always write the type on a variable or constant, even when Swift could infer it: `let barDayOrMonth: Date = dayOrMonth`, `var bars: [BarChartData.Bar] = []`, `private(set) var hasLoaded: Bool = false`. This covers stored properties, locals, `async let` and tuple bindings. `if let` / `guard let` unwrapping is the exception.
- Never force unwrap: no `!` on optionals, no `try!`, no `as!`. Unwrap with `guard let` or `if let`, or give a default with `??`. In tests, use `try #require(...)`.
- Use `guard let … else { return }` when the rest of the function needs the value. Use `if let` only when both branches do real work.
  ```swift
  guard let amount = draft.amount else {
      return []
  }
  ```
- Write `self.` only where it's required: in an `init` whose parameter has the same name as the property, and where the compiler asks for it. Leave it out everywhere else.

## Order inside a type

Members go in a fixed order, with a `// MARK: -` line before each group. Leave out a group, and its MARK, when the type has nothing for it.

View models and other classes:

```swift
@Observable
final class HomeViewModel {
    // MARK: - State
    var range: ChartRange
    private(set) var bars: [BarChartData.Bar] = []

    // MARK: - Dependencies
    private let repositories: Repositories
    private let defaults: UserDefaults

    // MARK: - Constants
    private static let rangeKey: String = "home.chartRange"

    // MARK: - Init
    init(…) { … }

    // MARK: - Entry point
    func onViewAppear() async { … }

    // MARK: - User actions
    func onUserDidSelectRange(_ range: ChartRange) { … }

    // MARK: - Loading
    private func reload() async { … }
}
```

- **State:** properties the view reads, then any computed properties built from them.
- **Dependencies:** the injected values, all `private let`.
- **Constants:** `private static let` values.
- **Init**.
- **Entry point:** `onViewAppear()` for a view model, or the type's non-private methods.
- **User actions:** the view model's `onUserDid…` methods.
- **Private methods**, in groups named after what they do (`Loading`, `Day changes`).

Views follow the same idea: properties, `init`, `body`, then the private pieces of the body under `// MARK: - Pieces`.

## Design values

- Text always goes through `.textStyle(...)` from MobileDesignSystem. Never `.font(.system(size:))` or raw `Font.custom` in views.
- Colours always come from MobileDesignSystem tokens (`.secondaryLabel`, `Color.separator`, `.accentGradient`). No hex values in views.
- Spacing, padding, corner radius and sizes come from MobileDesignSystem tokens too. No bare numbers such as `.padding(12)` or `spacing: 10` in views. A value that's missing is added to the package and to [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md) first.

## Comments

- **Names explain the code first.** A function's name says what it does (`thisWeekMonthOrYear(for:)`, `datesTheListCanShow(for:)`), and a variable's name says what it holds (`thisWeekDailyTotals`, not `week`). Split a long line into named steps. When the logic is still tricky after that (a rule, an edge case, why something is done a certain way), add a short `///` doc comment above it, with an example where it helps.
- No comment on every property, method or enum case. Put one short block above a type when it uses something unfamiliar (a lock, `AsyncStream`, an actor) or its purpose isn't obvious, saying what it does and why.
- Public API in our packages gets a `///` doc comment only when the name doesn't explain it, for example units, side effects or a rule the caller must follow.
