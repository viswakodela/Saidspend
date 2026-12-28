# Saidspend — local store updates

How screens find out that data in the local SwiftData store changed, without `@Query`, and how they refresh. Modules and the repositories are in [ARCHITECTURE.md](ARCHITECTURE.md); the decision not to use `@Query` is in [DECISIONS.md](DECISIONS.md).

| File | Role |
| --- | --- |
| `Packages/SaidspendRepository/…/Repositories/StoreChanges.swift` | `StoreChanges` protocol and the `StoreChange` cases (`.expenses`, `.categories`, `.repeatingExpenses`) |
| `Packages/SaidspendStoreSwiftData/…/SwiftDataStore.swift` | Keeps the list of listeners. `changes()` hands each screen its own stream; `commit(_:)` saves, then sends one change to every listener |
| `Saidspend/Features/Home/Views/HomeViewModel.swift` | Listens in `onViewAppear()` and reloads |

## Rules

Follow these whenever you touch the store or a screen that shows stored data.

**Adding a screen that shows stored data**
- Load and listen in the view model's `onViewAppear()`, called from the view's `.task`, so SwiftUI stops the listening when the screen goes away.
- Start listening with `await repositories.changes.changes()` before the first load, so no change slips through between the two.
- Reload in a `for await` loop over that stream. Each value is the set of kinds one save changed; skip saves that don't touch what the screen shows if that saves work.
- Never use `@Query`, and never import SwiftData in the app.

**Adding a store method that writes**
- Save only through `commit(...)`. Never call `modelContext.save()` anywhere else, or screens won't find out.
- Pass every change kind the write touches. Deleting a category moves expenses to Other, so it calls `commit(.categories, .expenses)`. Listeners get both in one value.

**Adding a stored entity**
- Add a case for it to `StoreChange`, and send it from every write method that changes it.

**Changes from outside the store** (iCloud, widgets, App Intents)
- Handle them inside `SwiftDataStore` and send them down the same stream. Screens must not listen for them directly.

## How a change reaches the screens

Screens never hold the stored entities. They hold copies: plain `Expense` structs the store hands out. A copy doesn't change when the database does, so the store has to tell screens "expenses changed", and each screen fetches fresh copies itself.

Here is the whole path when an expense is added:

```mermaid
sequenceDiagram
    participant Add as Add expense screen
    participant Store as SwiftDataStore actor
    participant Home as HomeViewModel

    Note over Home: Home appears, its task calls onViewAppear
    Home->>Store: changes
    Store-->>Home: its own mailbox, an AsyncStream
    Home->>Store: load recent expenses and totals
    Store-->>Home: Expense and DailyTotal structs
    Note over Home: waits in a for-await loop

    Add->>Store: save draft
    Note over Store: insert ExpenseEntity, commit saves to disk
    Store-->>Home: note in its mailbox, the set of expenses
    Home->>Store: reload: fetch fresh copies
    Store-->>Home: new structs
    Note over Home: sets observable properties, SwiftUI redraws

    Note over Home: Home leaves the screen and SwiftUI cancels its task
    Home->>Store: mailbox closes, onTermination removes it
```

1. **Home starts listening.** `.task` in `HomeContentView` calls `HomeViewModel.onViewAppear()`. It asks the store for a mailbox with `await repositories.changes.changes()`, which adds the mailbox's sending end to the store's `listeners`. Then it loads its data, then waits in a `for await` loop. Waiting uses no CPU; the loop sleeps until a note arrives.
2. **The user saves.** The add screen calls `repositories.expenses.save(draft)`. The store is an actor, so the call runs on the store's own thread.
3. **The store saves to disk.** `save(_:)` in `SwiftDataStore+Expenses.swift` inserts an `ExpenseEntity` and calls `commit(.expenses)`.
4. **The store announces the change.** `commit` in `SwiftDataStore.swift` calls `modelContext.save()` and, only if that succeeds, sends `[.expenses]` to every listener. This is the only way the app learns about a change: the store says so itself. Nothing watches the database.
5. **Every mailbox gets a note.** The store keeps one sending end (an `AsyncStream.Continuation`) per listening screen and calls `yield` on each. The store is an actor, so only one caller at a time touches the list; no lock is needed.
6. **Home reloads.** Its loop wakes and calls `reload()`, which fetches recent expenses and totals as new structs.
7. **SwiftUI redraws.** `reload()` sets the view model's properties. The view model is `@Observable`, so SwiftUI redraws only the views that read them.
8. **Home stops listening.** When Home leaves the screen, SwiftUI cancels its task. Cancelling the task that is waiting on the stream ends the loop and closes the stream, which calls `onTermination`. That closure asks the store to remove the mailbox from `listeners`.

## Many screens

The store doesn't know which screens show which expense. Every screen that's showing asks for its own mailbox, and every save sends a note to all of them. Each screen decides what to do with it. Screens that aren't showing have no mailbox; they load fresh data when they open.

A note is the set of kinds one save changed, such as `[.expenses]` or `[.categories, .expenses]`. It doesn't say which item changed. A detail screen showing one expense reloads even when a different expense changed. That costs a little extra work, not wrong data.

## Bursts

A burst is several notes arriving while a screen is still busy reloading. The notes wait in the mailbox, and the screen handles them one at a time, reloading once per note, even though one reload after the last note would show everything.

Mailboxes keep every note; nothing is thrown away. With 6 quick saves, Home reloads 6 times.

Today each user action is one save and one note, so bursts don't happen yet. Bursts will start with iCloud sync, which delivers data in many small pieces (see [What the change stream can't see](#what-the-change-stream-cant-see)).

## What the change stream can't see

Only saves that go through `SwiftDataStore.commit()` send notes. iCloud imports, and writes from a widget or App Intent in another process, don't. When those arrive, the store will listen for them itself and send notes down the same stream, as described in [ARCHITECTURE.md › iCloud](ARCHITECTURE.md#icloud-not-on-yet). Screens won't change.

---

# Not built: other approaches

Everything above describes the code as it is. This part doesn't. It records what was replaced and the alternatives that weren't picked, so the discussion doesn't have to start over. The choice is in [DECISIONS.md](DECISIONS.md). If the design changes again, record it there and rewrite the sections above.

## The earlier design (replaced 2026-11-30)

A separate `ChangeBroadcaster` class held the listeners behind an `OSAllocatedUnfairLock`, each mailbox kept only the newest 16 notes (`.bufferingNewest(16)`), and a save sent one note per kind, so renaming a category made Home reload twice. The current version does the same job with the store's own actor and less code.

## Other approaches considered

All of them keep SwiftData inside the store; they differ only in how screens are told.

| Approach | How it works | Trade-off |
| --- | --- | --- |
| **Change counter** | An `@Observable` object holds a number per kind; the store adds 1 after each save. Screens use `.task(id: version.expenses)`, and SwiftUI cancels and restarts the reload when the number changes. | No streams or locks in screens. A cancelled reload's queries still finish, so a little work is wasted in a burst. |
| **NotificationCenter** | The store posts a "store did change" notification; screens listen like Home does for `NSCalendarDayChanged`. | Familiar, but global and untyped. One reload per note. |
| **Shared data object** | An `@Observable` object on the main actor holds the data; the store refreshes it and screens read it directly. | Closest to `@Query`, but it has to know every screen's queries and holds the most in memory. |

Speed is about the same for all of them: telling a screen costs far less than the reload. What matters is how many reloads run. For iCloud, whichever is chosen, the store should merge a burst of remote changes into one note (wait a moment after the first, ignore the rest, then send once). A cheaper reload, such as computing Home's totals in one query, would help more than changing how screens are told.
