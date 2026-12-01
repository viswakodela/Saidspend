# Saidspend — testing

How tests are written in this project. Building and running them is in [AGENTS.md › Build and test](../AGENTS.md#build-and-test); how features are structured is in [CODE_PATTERNS.md](CODE_PATTERNS.md).

## Framework

- Swift Testing for everything: `import Testing`, `@Test`, `#expect`, `try #require(...)`. No XCTest for unit tests.
- Test logic such as date resolution ("last Friday"), amount parsing, category fallback, CSV export and notification scheduling.
- Keep the expense parser behind a protocol so tests and the debug mock parser can replace Foundation Models.

## Files, suites and tags

- One `@Suite` per file, and the file is named after the suite's type: `ExpenseDraftTests.swift` holds `struct ExpenseDraftTests`. Never put two suites in one file.
- Each feature gets a Swift Testing tag, for example `extension Tag { @Tag static var home: Self }`, and that feature's suites use it: `@Suite("Home view model", .tags(.home))`. The storage and design-system suites don't need tags.

## Writing a test

- **Name the test with its function name only.** No display string in `@Test`. The name says what's done and what should happen, as `<action>_<result>`, with `_when<Condition>` at the end when it matters: `renameCategory_sendsOneChange`, `reload_showsEmptyState_whenNoExpenses`. Suites keep their display name and tag: `@Suite("Home view model", .tags(.home))`.
- **Name the object under test `sut`** (system under test), created by a helper named `makeSUT(...)`, with SUT in capitals. Only the tested object is `sut`; fakes, sample data and other helpers keep descriptive names.
- **Every suite has a `makeSUT(...)`**, even when the thing under test is a static function or a plain value: it then returns that function's output (`SpendingBars.make(…)`) or the value (`ExpenseDraft(…)`). A suite that tests more than one kind of thing has one overload per kind, told apart by labels (`makeSUT(colorFor:)`, `makeSUT(valuesFor:)`).
- **Lay out the body as Given / When / Then**, each part under its comment. Leave out Given when there's nothing to set up. When the action can't be pulled out of the check, as with `#expect(throws:)`, label it `// When / Then`.
- **One When per test.** A test that would act, check, then act again is split into separate tests, one per action.
- **Helpers go at the bottom of the suite**, `private`, under `// MARK: - Helpers`. Helpers several suites share (dates, tags) go in a shared support file.

```swift
@Suite("Home view model", .tags(.home))
struct HomeViewModelTests {
    @Test
    func reload_showsMonthTotal() async throws {
        // Given
        let sut: HomeViewModel = try await makeSUT()
        …

        // When
        …

        // Then
        #expect(sut.monthTotal == 42)
    }

    // MARK: - Helpers

    private func makeSUT(
        periods: HomePeriods = HomePeriods(now: fixedDate, calendar: testCalendar)
    ) async throws -> HomeViewModel {
        HomeViewModel(
            repositories: try await Repositories.inMemory(),
            periods: periods
        )
    }
}
```

## How to test

- Pure logic (`HomePeriods`, `SpendingBars`) is tested directly.
- **Never widen access for tests.** Don't make a method internal or public just so a test can call it. Test through the same entry point the app uses.
- **Use the real store in memory, and a fake only for what it can't do.** View models are tested by injecting `try await Repositories.inMemory()`, which runs the real `SwiftDataStore` without touching disk. Write a small fake conforming to a repository protocol only when a test needs something the real store can't do, such as throwing an error. Also inject pinned values such as `HomePeriods(now: fixedDate, calendar: testCalendar)`, a throwaway `UserDefaults(suiteName: UUID().uuidString)` and a fresh `NotificationCenter()`. Each test starts `onViewAppear()` in a `Task`, waits for the published state, then cancels the task. To test reactions, change the store or post on the test's notification center.
- Store write methods are tested against an in-memory store, including the change they send (see [LOCAL_STORE_UPDATES.md](LOCAL_STORE_UPDATES.md)).

## Code style in tests

The code style in [AGENTS.md › Code rules](../AGENTS.md#code-rules) applies to tests too: explicit types on every variable, no force unwraps (use `try #require(...)`), and 3+ parameters one per line.
