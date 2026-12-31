# Saidspend — code patterns

How screens, view models and their pieces are put together. Follow these for every new feature. Formatting and line-level rules are in [CODE_STYLE.md](CODE_STYLE.md); this file is about structure. Home (`Saidspend/Features/Home/`) is the reference implementation.

## Naming and files

- Every SwiftUI view type ends in `View`: `HomeView`, `SummaryTilesView`, `ExpenseRowView`. Debug-only helper views too: `PreviewStoreView`.
- A screen's state lives in `<Screen>ViewModel` (`HomeViewModel`), never `Model` or `Store`. The property that holds it is always `viewModel`.
- One view per file, and the file is named after the type. Small pure helpers (`DateRanges`, `BarChartData`, `ChartRange`) get their own files too.
- An enum's name says what kind of thing it is, usually by ending in `Type`: `ReminderType`, `ChartType`.
- A protocol goes in the same file as the type that conforms to it: `NotificationScheduling` is in `LocalNotifications.swift`.
- A feature's files live in `Features/<Feature>/`, sorted into `Views/` (the screen's views, with child views in `Views/Components/`), `Models/` (plain types and logic), `Navigation/` (its route enum) and `Previews/` (debug preview helpers).
- **A view model sits next to its view**, in the same folder: `Views/HomeView.swift`, `Views/HomeContentView.swift`, `Views/HomeViewModel.swift`. Never a separate `ViewModels/` folder.

## View models

A view model is an `@Observable final class`. It holds the screen's state and talks to the store. It never imports SwiftUI, and it never reads `@Environment`. Animations belong in the view: no `withAnimation` in a view model. When only some changes should animate, the view model keeps a plain value that changes with them, and the view uses `.animation(_:value:)` on it, like `listUpdateCount` on All expenses.

### Dependency injection through `init`

Everything a view model depends on comes in through its initializer: the store (`Repositories`) plus values tests need to swap, such as `DateRanges`, the currency code or `UserDefaults`.

Rules:

- **Give every dependency except the store a default value** with the real app's value, so the screen creates it with just `HomeViewModel(repositories: repositories)`. Tests override only what they pin.
- **Callers never repeat a default.** Don't pass `currencyCode: Locale.current…` or `defaults: .standard` when that's already the default.
- **No dependencies passed into methods.** Write `onViewAppear()`, not `onViewAppear(repositories:)`. Everything the method needs is already stored.
- **Keep it simple.** Inject plain values (`dateRanges: DateRanges = DateRanges()`), not closures or factories that wrap them.

```swift
init(
    repositories: Repositories,
    dateRanges: DateRanges = DateRanges(),
    currencyCode: String = Locale.current.currency?.identifier ?? "USD",
    defaults: UserDefaults = .standard
)
```
- **`init` only stores things.** No loading, no `Task`, no subscribing. See "Why `init` must stay cheap" below.

### User actions: `onUserDid…`

Every user action goes through a view model method named `onUserDid<Action>`: `onUserDidTapAddManually()`, `onUserDidSelectRange(_:)`, `onUserDidTapSave()`. Views call these from buttons and pickers; they never set view model state directly.

- A picker binds through the method: `Binding(get: { viewModel.range }, set: { viewModel.onUserDidSelectRange($0) })`.
- Plain text a user types into a field (`amountText`) stays a bindable property.

### State the user picks

User choices that the view model's loading depends on (like the chart range) are `private(set)` properties on the view model, changed only through their `onUserDid…` method, not `@AppStorage` in the view. If a choice must be remembered, the view model writes it to the injected `UserDefaults` in `didSet` and reads it back in `init`.

### `onViewAppear()` loads, `reloadOnChanges()` listens

A view model starts its work with two methods, called one after the other from the view's `.task`:

- **`func onViewAppear() async`** loads the screen once, then returns. Before loading, it subscribes with `await repositories.changes.changes()` and keeps the stream, so a change made while it loads waits in line instead of being missed. See [LOCAL_STORE_UPDATES.md](LOCAL_STORE_UPDATES.md).
- **`func reloadOnChanges() async`** reads that stream and reloads on each change. It runs until SwiftUI cancels the task when the view goes away. A screen whose data never changes while it's open (like Manual entry's categories) only has `onViewAppear()`.

Keeping them apart means tests of the first load are a plain `await sut.onViewAppear()`; only tests about reacting to changes run `reloadOnChanges()`.

- **Views call them from a `.task` modifier, and only from there.** Never from `.onAppear`, an `init`, a button or a `Task { }` in the view.
- When a view model property should trigger a fresh load (like the chart range), use it as the task's `id`. Changing it cancels the running task and SwiftUI starts a new one, which calls both again.
- The actual fetching lives in a `private func reload() async` that catches its own errors and logs them with `os.Logger`. Nothing is shown on screen yet; error UI comes once the design has it.
  ```swift
  private static let logger: Logger = Logger(
      subsystem: Bundle.main.bundleIdentifier ?? "Saidspend",
      category: "Home"
  )

  private func reload() async {
      do {
          …
      } catch {
          Self.logger.error("Home couldn't load: \(error)")
      }
  }
  ```
- **`onViewAppear()`, `reloadOnChanges()` and the `onUserDid…` methods are the only non-private methods.** Everything else a view model does is `private`.

```swift
// View
.task(id: viewModel.range) {
    await viewModel.onViewAppear()
    await viewModel.reloadOnChanges()
}

// View model
@ObservationIgnored private var storeChanges: AsyncStream<Set<StoreChange>>?

func onViewAppear() async {
    storeChanges = await repositories.changes.changes()
    await reload()
}

func reloadOnChanges() async {
    guard let storeChanges else {
        return
    }
    for await _ in storeChanges {
        await reload()
    }
}
```

A screen that needs nothing as its `id` uses a plain `.task { … }`.

**Screens that show "today".** An injected `DateRanges` is fixed to the moment it was made. A view model that depends on the date also subscribes to `.NSCalendarDayChanged` in `onViewAppear()` and listens in `reloadOnChanges()`, running both loops side by side in a `withDiscardingTaskGroup`, and on each one calls a private `dayChanged()`, which rebuilds the date ranges for `.now` with the injected calendar and reloads. The `NotificationCenter` is injected (default `.default`) so tests can post the notification on their own center.

## Views

### A screen is two views: one reads the environment, one owns the view model

SwiftUI's environment can be read in `body` but not in a view's `init`, and the view model has to be built in `init` so it can get its dependencies there. So each screen is split in two:

- **`<Screen>View`** reads `@Environment(Repositories.self)` and, in its `body`, passes it into the content view's `init`. This is the view the rest of the app uses.
- **`<Screen>ContentView`** builds the view model in its `init`, owns it with `@State`, and draws the screen.

```swift
struct HomeView: View {
    @Environment(Repositories.self) private var repositories

    var body: some View {
        HomeContentView(repositories: repositories)
    }
}

struct HomeContentView: View {
    @State private var viewModel: HomeViewModel

    init(repositories: Repositories) {
        _viewModel = State(initialValue: HomeViewModel(repositories: repositories))
    }

    var body: some View {
        // the screen
        .task(id: viewModel.range) {
            await viewModel.onViewAppear()
        }
    }
}
```

No factories (`.live`) and no optional view models.

### Why `init` must stay cheap

`State(initialValue:)` is **not** lazy. Unlike `StateObject(wrappedValue:)`, which takes an `@autoclosure` and builds the object only once, `State` evaluates its value every time the view's `init` runs. When the parent's `body` runs again, a new `HomeContentView` is made and so is a new `HomeViewModel`. `@State` keeps the first instance and throws the new one away, so the screen's state is safe, but the view model's `init` itself runs again.

That's harmless as long as `init` only stores its dependencies. If it started a `Task`, subscribed to changes or did real work, that would repeat on every parent render. All work starts in `onViewAppear()`, which only runs from `.task` on the instance `@State` kept.

### Splitting a long `body`

- **A piece that can be reused** becomes its own `View` struct in `Views/Components/` (or in `SaidspendSharedUI` when other features use it), like `SummaryTilesView`.
- **A view modifier that knows nothing about expenses** goes in `MobileDesignSystem`, like `.readableWidth()`, even when only one screen uses it.
- **A piece used only here** stays in the same file as a private computed property, under `// MARK: - Pieces`:
  ```swift
  var body: some View {
      VStack {
          header
          SummaryTilesView(viewModel: viewModel)
      }
  }

  // MARK: - Pieces

  private var header: some View {
      Text(.homeTitle)
          .textStyle(.title1)
  }
  ```

### Child views

- Child views take the view model as `let viewModel: HomeViewModel`. Use `@Bindable var viewModel` only for plain bindable properties, such as a sheet item or typed text, never for state that has an `onUserDid…` method. (These replace `@ObservedObject`.)
- A screen that lists expenses gets delete and Undo from `ExpenseDeletionState`: its view model makes one as `deletion`, rows use `.swipeToDelete(expense, with: viewModel.deletion)`, and the screen uses `.expenseDeletionMessages(for: viewModel.deletion)`.
- An expense can also be deleted on its own screen. The list calls `deletion.onUserDidLeaveList(for: expense)` when a row opens one, and `deletion.onListAppear()` when it appears. If that expense was the last one deleted, the list shows its Undo message.
- Only `<Screen>View` reads `@Environment(Repositories.self)`. View models and content views get it through `init`.

## Sheets and forms

- **Build from the canvas.** Before building or changing a screen, read its artboard on the [design canvas](https://claude.ai/artifact/Eui8kysapj6oq6eT3TfQk7) (`project/<Screen>.dc.html`) and match it. Where it doesn't fit a native control, ask.
- Present sheets with `.bottomSheet(isPresented:)` or `.bottomSheet(item:)` from MobileDesignSystem, not `.sheet`. They open full height; pass `height: .content` only when the design calls for it. A sheet holds plain content, never its own `NavigationStack`.
- A sheet where the user types something uses `.blocksDismiss(viewModel.hasChanges) { … }` and shows an `.alert` ("Discard this expense?", Keep Editing / Discard). `hasChanges` compares the draft with how the sheet opened. The view model also holds `isConfirmingDiscard`, which shows the alert, and sets it in `onUserDidAttemptDismiss()`; the view only calls `dismiss()`.
- Text input goes through `InputField`. Rules about what may be typed live in a `TextInputFormatter` passed to it, not in the view or the view model.
- Required fields are decided by `ExpenseDraft.missingFields`; screens disable Save while `isComplete` is false.

## Navigation

- The root is a `TabView`. Each window has one `Router`, made in `RootTabView` and injected with `.environment(router)`. It holds the selected tab, each tab's open screens (`homePath` for Home) and which add-expense sheet is open. Each tab has its own `NavigationStack(path:)`.
- **Never use `NavigationLink`.** Push by appending a route: `router.homePath.append(.settings)`.
- Open an add-expense sheet by setting `router.addExpenseSheet` in the view model. `HomeTabView` presents it.
- Each tab's routes are a `Hashable` enum of its own (`HomeRoute` for Home). They live in the `CoreNavigation` package with `Router` and `AddExpenseSheet`. It has no views: only `App/Navigation/` turns a route or sheet into its view.
- A route carries ids, not models. The screen loads what it shows and goes back if it's gone, like `ExpenseDetailLoadingView`, which keeps the title, background and buttons in place while it loads.

## Strings

- All user-facing text lives in a String Catalog. The app uses `Saidspend/Localizable.xcstrings`; a package that has text gets its own catalog and `defaultLocalization: "en"`.
- Add the key to the catalog first (dotted keys such as `home.tile.today`, with a comment for translators), then use the symbol Xcode generates: `Text(.homeTileToday)`, `String(localized: .homeTileToday)`, `Text(.homeHeaderDate(date, day, days))`.
- Never write user-facing English as a literal in Swift. Inside a package, use the generated symbols too, as in the app. They're private to the package, so a text that another module shows goes in `SaidspendShared` and is made public in `CommonStrings`.
- Counts use plural variations in the catalog, not `if count == 1`.

## Previews

- Every view has a `#Preview`, with a dark variant where it matters.
- Wrap previews in `PreviewStoreView { … }` from `SaidspendPreviews`; a screen preview is then just `HomeView()`. It builds an in-memory store, fills it with `SampleData` (pass `sampleData: false` for the empty state) and injects it.
- For a screen's parts, also wrap in a helper that builds and loads the view model, such as `HomeViewModelPreviewView { viewModel in … }`.
- Preview helpers live behind `#if DEBUG`. A `#Preview` that uses one goes inside `#if DEBUG` too: Release builds compile previews, and fail without the helper.

## Tests

How to write tests, including how view models are tested, is in [TESTING.md](TESTING.md).
