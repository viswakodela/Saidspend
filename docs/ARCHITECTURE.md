# Saidspend — architecture

How the code is split into modules and how stored data reaches the screens. Decisions and their reasons are in [DECISIONS.md](DECISIONS.md).

## Modules

```
Saidspend (app)
  │  imports SaidspendModels, SaidspendRepository, SaidspendShared, SaidspendSharedUI, CoreNavigation and CoreVoice everywhere
  │  uses SaidspendPreviews only in previews, sample data and tests (#if DEBUG)
  │  imports SaidspendStoreSwiftData only in App/SaidspendApp.swift
  ▼
Packages/SaidspendRepository        protocols, Repositories         SaidspendModels, Observation
  ▲
  │ implements
Packages/SaidspendStoreSwiftData    @Model entities + @ModelActor   SaidspendModels, SaidspendRepository, SwiftData

Packages/SaidspendModels            plain structs                   Foundation only

Packages/SaidspendShared            dates, money, shared texts      SaidspendModels, SaidspendRepository

Packages/SaidspendSharedUI          expense row, delete alerts      SaidspendModels, SaidspendShared, MobileDesignSystem

Packages/CoreNavigation             router, tabs, routes, sheets    Foundation, Observation

Packages/CoreVoice                  listening, parsing              Speech, audio, Foundation Models only

Packages/SaidspendPreviews          sample data, preview store      the store, SaidspendModels, SaidspendRepository, MobileDesignSystem

Packages/MobileDesignSystem         text styles, colours, fonts    SwiftUI only

Packages/SaidspendTestSupport       test tags, for tests only       Testing
```

| Module | May import | Never imports |
| --- | --- | --- |
| `SaidspendModels` | Foundation | SwiftData, SwiftUI, any of our modules |
| `SaidspendRepository` | Foundation, Observation, `SaidspendModels` | SwiftData, SwiftUI, any other of our modules |
| `SaidspendStoreSwiftData` | `SaidspendModels`, `SaidspendRepository`, SwiftData | SwiftUI, the app |
| `SaidspendShared` | Foundation, `SaidspendModels`, `SaidspendRepository` | SwiftData, SwiftUI, the store, the app |
| `SaidspendSharedUI` | SwiftUI, `MobileDesignSystem`, `SaidspendModels`, `SaidspendShared` | `SaidspendRepository`, the store, the app |
| `CoreNavigation` | Foundation, Observation | Any of our modules |
| `CoreVoice` | Apple's speech, audio and Foundation Models frameworks | SwiftUI, any of our modules |
| `SaidspendPreviews` | SwiftUI, `MobileDesignSystem`, `SaidspendModels`, `SaidspendRepository`, `SaidspendStoreSwiftData` | The app |
| `MobileDesignSystem` | SwiftUI | The storage modules, the app |
| `SaidspendTestSupport` | Testing | Any of our modules |
| App | All but `SaidspendTestSupport`, which only test targets import | `SaidspendStoreSwiftData` outside `SaidspendApp.swift` |

## SaidspendModels

Plain value types that screens use. All are `Sendable` and `Hashable`; the saved ones are `Identifiable` by our own `UUID`, never a SwiftData identifier.

| Type | What it is |
| --- | --- |
| `Expense` | A saved expense. Always complete: it has an amount and a category (Other if nothing else), and carries a copy of that category for list rows. |
| `ExpenseCategory` | A category. `builtIn` is set for the nine defaults and `nil` for custom ones. (Not `Category`: that name clashes with an Objective-C runtime type.) |
| `ExpenseDraft` | An expense being filled in or checked: the voice confirm card, manual entry, or the edit screen. Fields can be empty; `missingFields` says what the confirm card should highlight. Only the amount is required. |
| `RepeatSchedule` | How often an expense repeats, and the last day it can. `RepeatFrequency` works out the dates. |
| `RepeatingExpense` | What each new one copies, its schedule and first date. An `Expense` points to it with `repeatingExpenseID`. |
| `UpcomingRepeatingExpense` | One that still repeats, with its next expense, for the Repeating list. |
| `DeletedRepeatingExpense` | Everything that deleting an expense and all later ones removed, for Undo. |
| `DeletedExpense` | What was deleted last: one expense, or one and all later ones. |
| `CategoryName` | A typed category name and the rules it has to follow. The store and the screens both check names with it. |
| `CategoryNameErrorType` | The name rules a category name can break: empty, without letters, too long, or already used. |
| `BuiltInCategory` | The nine defaults, with their names, SF Symbols and order. |
| `DailyTotal`, `CategoryTotal` | Totals calculated in the store for the charts and Categories screen. |

## SaidspendRepository

What the store offers, as protocols, and the errors it throws.

| Type | What it is |
| --- | --- |
| `RepositoryError` | `incompleteDraft(missing:)`, `notFound`, and `builtInCategoryCannotBeChanged`. |

Protocols:

- **`ExpenseRepository`**: read (by ID, by date range, search, all, the oldest expense's date), totals per currency (by day, by category, or everything up to a date), possible duplicates for a draft, save / update / delete / restore (Undo) / delete all, what was deleted last, changing or deleting an expense and all later ones, listing and stopping repeating expenses, and adding the ones that are due.
- **`CategoryRepository`**: list, create, update (name and symbol), count the expenses in one, delete (moves expenses to Other), and seed the defaults.
- **`StoreChanges`**: `await changes()` returns an `AsyncStream<Set<StoreChange>>`. Each value is the set of kinds one save changed (`.expenses`, `.categories`, `.repeatingExpenses`). Every listener gets every change.

`Repositories` holds the three, and is what screens get their data from. The app creates the store and puts it in there. It's on the main actor; the rest of this package isn't tied to an actor.

Protocol methods describe intent (`expenses(in:)`, `search(_:in:categoryID:)`). They never take SwiftData types such as `#Predicate`, `SortDescriptor` or `PersistentIdentifier`.

## SaidspendShared

Code with no views that more than one feature uses: `DateRanges`, `UpcomingExpenses`, `ExpenseDay`, money formatting, and extensions of the structs, such as what the expense form reads from an `ExpenseDraft`. It also has `ExpenseDeletionState`, which deletes with Undo.

- It has the app's Swift settings, so its types are on the main actor by default, like the app's.
- A type is `public` only when another module uses it. The parts only one feature needs stay with that feature, such as `DateRanges+ChartRange` in Home.
- A text that more than one module shows lives in its String Catalog and is made public in `CommonStrings`.

## SaidspendSharedUI

Views that more than one feature shows and that know our own types: `ExpenseRowView`, and `.expenseDeletionMessages(for:)` with its Undo message and questions. A view that only takes plain strings belongs in `MobileDesignSystem`, and one that a single feature shows stays with that feature.

## CoreNavigation

`Router` holds what's open in a window: the selected tab, each tab's screens and the add-expense sheet. `AppTab`, `HomeRoute` and `AddExpenseSheet` list what can be open, not what it looks like. With them, a feature opens another feature's screen without importing that feature. The app turns each route and sheet into its view.

A route carries only ids, never an `Expense`, because this package can't import ours. The screen loads the rest from the store.

## CoreVoice

Listening to the mic, picking out the words for each expense, reading amounts, dates and currencies from them, and checking whether voice is available. The voice screens stay in the app, and so does `HeardExpenseParser`, which turns the words into the confirm card's expenses. Home, Settings, Categories and Onboarding use the check without needing those screens.

## SaidspendPreviews

The store in memory, sample expenses, and `PreviewStoreView`, for previews and tests. It's the only module besides the app that may import the store, so a package can have previews with real data. All of it is inside `#if DEBUG`, so a release build has none of it.

## SaidspendStoreSwiftData

- `ExpenseEntity`, `CategoryEntity` and `RepeatingExpenseEntity` are the `@Model` classes. They're `internal` and never leave the module. They follow CloudKit's rules: defaults or optionals everywhere, optional relationships, no `.unique`.
- `SchemaV2` is the current version of the stored data. `SchemaV1.swift` keeps a frozen copy of the first models, so `SaidspendMigrationPlan` can upgrade a database made with them. A change to an entity means freezing the current models the same way, then adding the next version and a migration stage.
- `SwiftDataStore` is a `@ModelActor` that implements all three protocols. It only returns structs. Called directly from a view model, it can run on the main thread, so start slow calls with `async let`. It owns the business rules: category names (through `CategoryName`), fixed built-ins, moving expenses to Other, merging duplicate built-ins, and the duplicate-expense check.
- Expenses are saved with the day only: the store sets the date to the start of the day, so no time of day is kept.
- `addDueRepeatingExpenses(asOf:)` adds the repeating expenses that are due, any that were missed, and the next one of each for Upcoming. `SaidspendApp` calls it on launch and when the day changes. The store counts how many each one has added, including deleted ones, so a deleted expense never comes back.
- `updateThisAndLater(_:with:)` changes an expense and every later one. A new date moves the later ones too. A new frequency leaves the ones up to today on their dates. `deleteThisAndLater(_:)` returns what it removed, so `restore(_:)` can put it back.
- `lastDeletedExpense()` returns the last delete, kept in memory only. Restoring or deleting everything clears it.
- `SwiftDataStore.make(.local)` opens `Saidspend.store` on disk; `.inMemory` is for tests and previews.
- It keeps the list of listeners itself. After every successful save, it sends one `Set<StoreChange>` to all of them.

## How a screen gets data

1. `SaidspendApp` creates the store, wraps it in a `Repositories` object (`expenses`, `categories`, `changes`, each typed as its protocol) and injects it with `.environment(repositories)`. It seeds the default categories on launch.
2. A screen reads it with `@Environment(Repositories.self)`. Its `@Observable` view model first starts listening with `repositories.changes.changes()`, then loads what it needs through the repository (for example `expenses(in:)` for this month). Listening first means no change can slip through between the two.
3. When a change it cares about arrives, it runs its queries again.

There's no `@Query`, and screens never see SwiftData.

How a saved change travels from the store to every screen, with a diagram, is in [LOCAL_STORE_UPDATES.md](LOCAL_STORE_UPDATES.md).

## iCloud (not on yet)

Turning on sync changes only `SaidspendStoreSwiftData` and the app's capabilities:

- A new `Storage` case that configures the container with `cloudKitDatabase: .private("iCloud.…")`.
- The app target gets the iCloud (CloudKit) capability and Background Modes ▸ Remote notifications.
- The store listens for remote-change notifications, merges duplicate built-ins, and sends `.expenses` / `.categories` down the same change stream. Screens need no changes.

CloudKit container IDs can never be deleted, so check the name before creating one. CloudKit's production schema can only grow, so entity changes need care. The structs in `SaidspendModels` aren't stored, so they can change freely.

## Tests

| Target | Covers |
| --- | --- |
| `SaidspendModelsTests` | `ExpenseDraft` rules, repeat dates, category name rules and the built-in category list |
| `SaidspendSharedTests` | Dates, expenses grouped by day, money as text, the draft's date and repeat |
| `CoreNavigationTests` | Going back to a tab's first screen |
| `CoreVoiceTests` | Reading spoken amounts, dates and currencies, building the transcript, sound levels, and whether voice is available |
| `SaidspendStoreSwiftDataTests` | Everything the store does, against an in-memory store |
| `SaidspendTests` | Logic in the app itself (date resolution and others, coming next) |
| `MobileDesignSystemTests` | Text styles and colour tokens |

All seven are in `Saidspend.xctestplan`, so ⌘U on the Saidspend scheme runs them.
