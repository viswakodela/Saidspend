# Saidspend — local store updates

How screens find out that data in the local SwiftData store changed, without `@Query`, and how they refresh. Modules and the repositories are in [ARCHITECTURE.md](ARCHITECTURE.md); the decision not to use `@Query` is in [DECISIONS.md](DECISIONS.md).

| File | Role |
| --- | --- |
| `Packages/SaidspendRepository/…/Repositories/StoreChanges.swift` | `StoreChanges` protocol and the `StoreChange` cases (`.expenses`, `.categories`) |
| `Packages/SaidspendStoreSwiftData/…/SwiftDataStore.swift` | `commit(_:)`: saves, then sends the change |
| `Packages/SaidspendStoreSwiftData/…/ChangeBroadcaster.swift` | One mailbox (`AsyncStream`) per listener |
| `Saidspend/Features/Home/Views/HomeViewModel.swift` | Listens in `onViewAppear()` and reloads |

## Rules

Follow these whenever you touch the store or a screen that shows stored data.

**Adding a screen that shows stored data**
- Load and listen in the view model's `onViewAppear()`, called from the view's `.task`, so SwiftUI stops the listening when the screen goes away.
- Start listening with `repositories.changes.changes()` before the first load, so no change slips through between the two.
- Reload in a `for await` loop over that stream. Skip change kinds the screen doesn't show if that saves work.
- Never use `@Query`, and never import SwiftData in the app.

**Adding a store method that writes**
- Save only through `commit(...)`. Never call `modelContext.save()` anywhere else, or screens won't find out.
- Pass every change kind the write touches. Deleting a category moves expenses to Other, so it passes `.categories` and `.expenses`.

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
    participant BC as ChangeBroadcaster
    participant Home as HomeViewModel

    Note over Home: Home appears, its task calls onViewAppear
    Home->>BC: changes
    BC-->>Home: its own mailbox, an AsyncStream
    Home->>Store: load recent expenses and totals
    Store-->>Home: Expense and DailyTotal structs
    Note over Home: waits in a for-await loop

    Add->>Store: save draft
    Note over Store: insert ExpenseEntity, commit saves to disk
    Store->>BC: send expenses change
    BC-->>Home: note in its mailbox
    Home->>Store: reload: fetch fresh copies
    Store-->>Home: new structs
    Note over Home: sets observable properties, SwiftUI redraws

    Note over Home: Home leaves the screen and SwiftUI cancels its task
    Home->>BC: mailbox closes, onTermination removes it
```

1. **Home starts listening.** `.task` in `HomeContentView` calls `HomeViewModel.onViewAppear()`. It asks for a mailbox, loads its data, then waits in a `for await` loop. Waiting uses no CPU; the loop sleeps until a note arrives.
2. **The user saves.** The add screen calls `repositories.expenses.save(draft)`. The store is an actor, so the call runs on the store's own thread.
3. **The store saves to disk.** `save(_:)` in `SwiftDataStore+Expenses.swift` inserts an `ExpenseEntity` and calls `commit(.expenses)`.
4. **The store announces the change.** `commit` in `SwiftDataStore.swift` calls `modelContext.save()` and, only if that succeeds, `broadcaster.send(.expenses)`. This is the only way the app learns about a change: the store says so itself. Nothing watches the database.
5. **Every mailbox gets a note.** `ChangeBroadcaster` keeps one mailbox (an `AsyncStream` continuation) per listening screen and drops the note into each.
6. **Home reloads.** Its loop wakes and calls `reload()`, which fetches recent expenses and totals as new structs.
7. **SwiftUI redraws.** `reload()` sets the view model's properties. The view model is `@Observable`, so SwiftUI redraws only the views that read them.
8. **Home stops listening.** When Home leaves the screen, SwiftUI cancels its task. The loop ends, the stream terminates, and `onTermination` removes the mailbox from the broadcaster.

## Many screens

The store doesn't know which screens show which expense. Every screen that's showing asks for its own mailbox, and every save sends a note to all of them. Each screen decides what to do with it. Screens that aren't showing have no mailbox; they load fresh data when they open.

A note says only `.expenses` or `.categories`, not which item changed. A detail screen showing one expense reloads even when a different expense changed. That costs a little extra work, not wrong data.

## Bursts

A burst is several notes arriving while a screen is still busy reloading. The notes wait in the mailbox, and the screen handles them one at a time, reloading once per note, even though one reload after the last note would show everything.

Each mailbox is created with `.bufferingNewest(16)`: it holds the latest 16 waiting notes and throws older ones away. With 6 quick changes, Home reloads 6 times.

| Notes arriving during one reload | Mailbox holds 16 (today) | Mailbox holds the newest 1 |
| --- | --- | --- |
| 5 | 5 more reloads | 1 more reload, 4 notes thrown away |

Today each user action is one save, so bursts don't happen yet. Deleting a category is the closest: it sends `.categories` and `.expenses`, so Home reloads twice. Bursts will start with iCloud sync, which delivers data in many small pieces (see [What the change stream can't see](#what-the-change-stream-cant-see)).

## What the change stream can't see

Only saves that go through `SwiftDataStore.commit()` send notes. iCloud imports, and writes from a widget or App Intent in another process, don't. When those arrive, the store will listen for them itself and send notes down the same stream, as described in [ARCHITECTURE.md › iCloud](ARCHITECTURE.md#icloud-not-on-yet). Screens won't change.

---

# Not built: other approaches

Everything above describes the code as it is. This part doesn't. It records alternatives that were discussed, so the discussion doesn't have to start over. None of them is decided; if one is picked, record it in [DECISIONS.md](DECISIONS.md) and rewrite the sections above.

## Other approaches considered

All of them keep SwiftData inside the store; they differ only in how screens are told.

| Approach | How it works | Trade-off |
| --- | --- | --- |
| **Simpler stream** | The store actor keeps the mailbox list itself (no `ChangeBroadcaster`, no lock), mailboxes keep every note, and each save sends one note. Getting a mailbox becomes `await changes()`. | Easiest to read. Same speed as today. One reload per note in a burst. |
| **Change counter** | An `@Observable` object holds a number per kind; the store adds 1 after each save. Screens use `.task(id: version.expenses)`, and SwiftUI cancels and restarts the reload when the number changes. | No streams or locks in screens. A cancelled reload's queries still finish, so a little work is wasted in a burst. |
| **NotificationCenter** | The store posts a "store did change" notification; screens listen like Home does for `NSCalendarDayChanged`. | Familiar, but global and untyped. One reload per note. |
| **Shared data object** | An `@Observable` object on the main actor holds the data; the store refreshes it and screens read it directly. | Closest to `@Query`, but it has to know every screen's queries and holds the most in memory. |

Speed is about the same for all of them: telling a screen costs far less than the reload. What matters is how many reloads run. For iCloud, whichever is chosen, the store should merge a burst of remote changes into one note (wait a moment after the first, ignore the rest, then send once). A cheaper reload, such as computing Home's totals in one query, would help more than changing how screens are told.
