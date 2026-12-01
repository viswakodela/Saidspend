# Saidspend — testing

How tests are written in this project. Building and running them is in [AGENTS.md › Build and test](../AGENTS.md#build-and-test); how features are structured is in [CODE_PATTERNS.md](CODE_PATTERNS.md).

## Framework

- Swift Testing for everything: `import Testing`, `@Test`, `#expect`, `try #require(...)`. No XCTest for unit tests.
- Test logic such as date resolution ("last Friday"), amount parsing, category fallback, CSV export and notification scheduling.
- Keep the expense parser behind a protocol so tests and the debug mock parser can replace Foundation Models.

## Files, suites and tags

- One `@Suite` per file, and the file is named after the suite's type: `ExpenseDraftTests.swift` holds `struct ExpenseDraftTests`. Never put two suites in one file.
- Each feature gets a Swift Testing tag, for example `extension Tag { @Tag static var home: Self }`, and that feature's suites use it: `@Suite("Home view model", .tags(.home))`. The storage and design-system suites don't need tags.

## Naming the object under test

The object a test is about is the system under test (SUT).

- Create it with a helper named `makeSUT(...)`, with SUT in capitals.
- Store it in a variable named `sut`.

```swift
@Test("Loads this month's total")
func monthTotal() async throws {
    let sut: HomeViewModel = try await makeSUT()
    // …
    #expect(sut.monthTotal == 42)
}

private func makeSUT(
    periods: HomePeriods = HomePeriods(now: fixedDate, calendar: testCalendar)
) async throws -> HomeViewModel {
    HomeViewModel(
        repositories: try await Repositories.inMemory(),
        periods: periods
    )
}
```

Only the tested object is `sut`. Fakes, sample data and other helpers keep descriptive names.

## How to test

- Pure logic (`HomePeriods`, `SpendingBars`) is tested directly.
- **Never widen access for tests.** Don't make a method internal or public just so a test can call it. Test through the same entry point the app uses.
- View models are tested by injecting `try await Repositories.inMemory()`, pinned values such as `HomePeriods(now: fixedDate, calendar: testCalendar)`, a throwaway `UserDefaults(suiteName: UUID().uuidString)` and a fresh `NotificationCenter()`. Each test starts `onViewAppear()` in a `Task`, waits for the published state, then cancels the task. To test reactions, change the store or post on the test's notification center.
- Store write methods are tested against an in-memory store, including the change they send (see [LOCAL_STORE_UPDATES.md](LOCAL_STORE_UPDATES.md)).

## Code style in tests

The code style in [AGENTS.md › Code rules](../AGENTS.md#code-rules) applies to tests too: explicit types on every variable, no force unwraps (use `try #require(...)`), and 3+ parameters one per line.
