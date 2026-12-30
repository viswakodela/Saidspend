# Saidspend — testing

How tests are written in this project. Building and running them is in [AGENTS.md › Build and test](../AGENTS.md#build-and-test); how features are structured is in [CODE_PATTERNS.md](CODE_PATTERNS.md).

## Framework

- Swift Testing for everything: `import Testing`, `@Test`, `#expect`, `try #require(...)`. No XCTest for unit tests.
- Test logic such as date resolution ("last Friday"), amount parsing, category fallback, CSV export and notification scheduling.
- Keep the expense parser behind a protocol so tests and the debug mock parser can replace Foundation Models.

## Files, suites and tags

- One `@Suite` per file, and the file is named after the suite's type: `ExpenseDraftTests.swift` holds `struct ExpenseDraftTests`. Never put two suites in one file.
- Each feature gets a Swift Testing tag, for example `extension Tag { @Tag static var home: Self }`, and that feature's suites use it: `@Suite("Home view model", .tags(.home))`. The storage and design-system suites don't need tags.
- A package's tests declare the tags they use in their own `Tags.swift`, with the same names as in the app. Running one tag then picks up the app's and the packages' suites.

## Writing a test

- **Name the test with its function name only.** No display string in `@Test`. The name says what's done and what should happen, as `<action>_<result>`, with `_when<Condition>` at the end when it matters: `renameCategory_sendsOneChange`, `reload_showsEmptyState_whenNoExpenses`. Suites keep their display name and tag: `@Suite("Home view model", .tags(.home))`.
- **Name the object under test `sut`** (system under test), created by a helper named `makeSUT(...)`, with SUT in capitals. Only the tested object is `sut`; fakes, sample data and other helpers keep descriptive names.
- **Every suite has a `makeSUT(...)`**, even when the thing under test is a static function or a plain value: it then returns that function's output (`BarChartData.make(…)`) or the value (`ExpenseDraft(…)`). A suite that tests more than one kind of thing has one overload per kind, told apart by labels (`makeSUT(colorFor:)`, `makeSUT(valuesFor:)`).
- **Lay out the body as Given / When / Then**, each part under its comment. Leave out Given when there's nothing to set up. When the action can't be pulled out of the check, as with `#expect(throws:)`, label it `// When / Then`.
- **One When per test.** A test that would act, check, then act again is split into separate tests, one per action.
- **Group a suite's tests by what they cover**, each group under a `// MARK: -` line, such as `// MARK: - Range` or `// MARK: - Donut chart` in the Home view model suite.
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
        dateRanges: DateRanges = DateRanges(now: fixedDate, calendar: testCalendar)
    ) async throws -> HomeViewModel {
        HomeViewModel(
            repositories: try await Repositories.inMemory(),
            dateRanges: dateRanges
        )
    }
}
```

## How to test

- Pure logic (`DateRanges`, `BarChartData`) is tested directly.
- **Never widen access for tests.** Don't make a method internal or public just so a test can call it. Test through the same entry point the app uses.
- **Use the real store in memory, and a fake only for what it can't do.** View models are tested by injecting `try await Repositories.inMemory()` from `SaidspendPreviews`, which runs the real `SwiftDataStore` without touching disk. Write a small fake conforming to a repository protocol only when a test needs something the real store can't do, such as throwing an error. Also inject pinned values such as `DateRanges(now: fixedDate, calendar: testCalendar)`, a throwaway `UserDefaults(suiteName: UUID().uuidString)` and a fresh `NotificationCenter()`. To test reactions, change the store or post on the test's notification center.
### Testing a view model's loading and listening

- **The first load:** `await sut.onViewAppear()`, then `#expect`. It loads once and returns, so nothing else is needed.
- **Reacting to changes:** call `await sut.onViewAppear()` first (it starts listening), then run `reloadOnChanges()` in a `Task`, because it runs until cancelled. Cancel it with `defer { listening.cancel() }` so it doesn't outlive the test. Make the change (save to the store, or post on the test's notification center), then `await waitForChange { … }`.
- `waitForChange` (in `WaitForChange.swift`) uses `withObservationTracking` to wake exactly when the view model's observed state changes, so there's no sleeping or polling. These tests carry `.timeLimit(.minutes(1))`, so a change that never comes fails the test instead of hanging it.

### No flaky tests, no hidden mechanics

- **Never wait on time.** No `Task.sleep`, fixed delays or "try again in a moment" in tests. Wait for a real signal: the call returning, an `await` on the value itself, or the observed state changing.
- **If a test needs a non-obvious mechanism** (a `Task` it cancels, a private `NotificationCenter`, a helper that waits), explain why in a short comment above the suite and in this file. Nobody should have to work out a test's plumbing from the code alone.

- Store write methods are tested against an in-memory store, including the change they send (see [LOCAL_STORE_UPDATES.md](LOCAL_STORE_UPDATES.md)).

### Testing time limits

- A view model that waits for a time limit takes a `clock: any Clock<Duration>` (default `ContinuousClock()`). Tests pass a `ManualClock`, which moves only on `advance(by:)`.
- A timer starts in its own task, so wait for it before moving the time: `await clock.waitForSleeps(2)` returns once two sleeps have been asked for in total. Then `clock.advance(by: .seconds(5))` and `await waitForChange { … }`.
- To check that something did *not* end early, look at `clock.pendingDeadlines` instead of waiting.
- `VoiceTimingTests` is the example. It also uses `FakeSpeechListener` and `FakeExpenseParser`, because the store has no stand-in for the mic or the model.

## Voice sentences (real model)

`VoiceSentenceTests` says real sentences to the on-device model and checks what the confirm card would show. The model doesn't always answer the same way, so the suite has the `realModel` tag and the Saidspend test plan excludes that tag: ⌘U and CI never run it. It also skips itself without Apple Intelligence.

Run it after changing the model's instructions or `@Guide`s, on a device or Mac with Apple Intelligence: run the suite from the Test navigator. A failure names the sentence. Add a sentence for every voice bug found on a device.

The suite stays in the app's tests, because it needs the default categories from the store. The sentences are in `VoiceSentences.swift`, in two lists, each with its own test:

- `tuningSentences` are for working on the instructions. New sentences go here.
- `heldBackSentences` only judge a finished change. Never adjust the instructions to fix one. If the first list improves and this one doesn't, the change only fits the sentences it was tuned on.

## Code style in tests

The code style in [AGENTS.md › Code rules](../AGENTS.md#code-rules) applies to tests too: explicit types on every variable, no force unwraps (use `try #require(...)`), and 3+ parameters one per line.
