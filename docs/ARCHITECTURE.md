# Saidspend — architecture

How the code is split into modules and how stored data reaches the screens. Decisions and their reasons are in [DECISIONS.md](DECISIONS.md).

## Modules

```
Saidspend (app)
  │  imports SaidspendRepository, SaidspendShared, SaidspendSharedUI, CoreNavigation and CoreVoice everywhere
  │  uses SaidspendPreviews only in previews, sample data and tests (#if DEBUG)
  │  imports SaidspendStoreSwiftData only in App/SaidspendApp.swift
  ▼
Packages/SaidspendRepository        structs + protocols        Foundation, Observation
  ▲
  │ implements
Packages/SaidspendStoreSwiftData    @Model entities + @ModelActor   SaidspendRepository, SwiftData

Packages/SaidspendShared            dates, money, shared texts      SaidspendRepository

Packages/SaidspendSharedUI          expense row, form fields        SaidspendShared, SaidspendRepository, MobileDesignSystem

Packages/CoreNavigation             router, tabs, routes, sheets    Foundation, Observation

Packages/CoreVoice                  listening, parsing              Speech, audio, Foundation Models only

Packages/SaidspendPreviews          sample data, preview store      the store, SaidspendRepository, MobileDesignSystem

Packages/MobileDesignSystem         text styles, colours, fonts    SwiftUI only

Packages/SaidspendTestSupport       test tags, for tests only       Testing
```

| Module | May import | Never imports |
| --- | --- | --- |
| `SaidspendRepository` | Foundation, Observation | SwiftData, SwiftUI, any of our modules |
| `SaidspendStoreSwiftData` | `SaidspendRepository`, SwiftData | SwiftUI, the app |
| `SaidspendShared` | Foundation, `SaidspendRepository` | SwiftData, SwiftUI, the store, the app |
| `SaidspendSharedUI` | SwiftUI, `MobileDesignSystem`, `SaidspendRepository`, `SaidspendShared` | The store, the app |
| `CoreNavigation` | Foundation, Observation | Any of our modules |
| `CoreVoice` | Apple's speech, audio and Foundation Models frameworks | SwiftUI, any of our modules |
| `SaidspendPreviews` | SwiftUI, `MobileDesignSystem`, `SaidspendRepository`, `SaidspendStoreSwiftData` | The app |
| `MobileDesignSystem` | SwiftUI | The storage modules, the app |
| `SaidspendTestSupport` | Testing | Any of our modules |
| App | All but `SaidspendTestSupport`, which only test targets import | `SaidspendStoreSwiftData` outside `SaidspendApp.swift` |

## SaidspendRepository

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
| `BuiltInCategory` | The nine defaults, with their names, SF Symbols and order. |
| `DailyTotal`, `CategoryTotal` | Totals calculated in the store for the charts and Categories screen. |
| `RepositoryError` | `incompleteDraft(missing:)`, `notFound`, and the category name rules. |

Protocols:

- **`ExpenseRepository`**: read (by ID, by date range, search, all, the oldest expense's date), totals per currency (by day, by category, or everything up to a date), possible duplicates for a draft, save / update / delete / restore (Undo) / delete all, what was deleted last, changing or deleting an expense and all later ones, listing and stopping repeating expenses, and adding the ones that are due.
- **`CategoryRepository`**: list, create, update (name and symbol), count the expenses in one, delete (moves expenses to Other), and seed the defaults.
- **`StoreChanges`**: `await changes()` returns an `AsyncStream<Set<StoreChange>>`. Each value is the set of kinds one save changed (`.expenses`, `.categories`, `.repeatingExpenses`). Every listener gets every change.

`Repositories` holds the three, and is what screens get their data from. The app creates the store and puts it in there. It's on the main actor; the rest of this package isn't tied to an actor.

Protocol methods describe intent (`expenses(in:)`, `search(_:in:categoryID:)`). They never take SwiftData types such as `#Predicate`, `SortDescriptor` or `PersistentIdentifier`.

## SaidspendShared

Code with no views that more than one feature uses: `DateRanges`, `UpcomingExpenses`, `ExpenseDay`, money formatting, and extensions of the repository's types, such as what the expense form reads from an `ExpenseDraft`. It also has `ExpenseDeletionState`, which deletes with Undo.

- It has the app's Swift settings, so its types are on the main actor by default, like the app's.
- A type is `public` only when another module uses it. The parts only one feature needs stay with that feature, such as `DateRanges+ChartRange` in Home.
- A text that more than one module shows lives in its String Catalog and is made public in `CommonStrings`.

## SaidspendSharedUI

| `SaidspendSharedUITests` | The category form's view model |
| `CoreNavigationTests` | Going back to a tab's first screen |
| `CoreVoiceTests` | Reading spoken amounts, dates and currencies, building the transcript, sound levels, and whether voice is available |
| `SaidspendStoreSwiftDataTests` | Everything the store does, against an in-memory store |
| `SaidspendTests` | Logic in the app itself (date resolution and others, coming next) |
| `MobileDesignSystemTests` | Text styles and colour tokens |

All eight are in `Saidspend.xctestplan`, so ⌘U on the Saidspend scheme runs them.
