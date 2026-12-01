# Saidspend — agent brief

Saidspend is a native iOS expense tracker. The headline feature is adding an expense by speaking: speech is transcribed on the device and Apple's on-device model (Foundation Models) turns it into a structured expense. No expense data or audio ever leaves the phone. Manual entry is always available and is the default.

This file is the single source of truth for AI coding tools. `CLAUDE.md` only points here.

## Read these first

| File | What it holds |
| --- | --- |
| [docs/PRODUCT.md](docs/PRODUCT.md) | Full product spec: flows, screens, edge cases, data, settings, developer mode |
| [docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md) | Text styles, colour tokens, gradient, components, links to the design canvas and Inspect page |
| [docs/CODE_PATTERNS.md](docs/CODE_PATTERNS.md) | How to build a feature: view and view model naming, dependency injection, loading, navigation, strings, previews, tests |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Modules, dependency rules, and how storage works (repositories, store, change stream, iCloud) |
| [docs/LOCAL_STORE_UPDATES.md](docs/LOCAL_STORE_UPDATES.md) | How screens learn that stored data changed and refresh without `@Query`, and the rules for new screens, store writes and entities |
| [docs/DECISIONS.md](docs/DECISIONS.md) | What was decided and why. Check here before changing direction |
| [docs/OPEN_QUESTIONS.md](docs/OPEN_QUESTIONS.md) | Design gaps still to settle, grouped by screen. Check the screen's section before building it |

The [design canvas](https://claude.ai/artifact/Eui8kysapj6oq6eT3TfQk7) holds every screen. Read a screen's artboard (`project/<Screen>.dc.html`) before building or changing it, and match it.

If code and docs disagree, ask. Do not silently pick one.

## Stack

- **Platform:** iPhone only for v1. Minimum iOS 17.6. Voice features need iOS 26+ with Apple Intelligence.
- **Language:** Swift 6 language mode, strict concurrency. The target uses `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` and approachable concurrency, so types are `@MainActor` unless marked `nonisolated`.
- **UI:** SwiftUI only. No UIKit unless SwiftUI has no way to do it.
- **Storage:** SwiftData behind repository protocols (see [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)). Local only for now; CloudKit sync through the user's private iCloud database comes later.
- **Charts:** Swift Charts.
- **Speech:** `SpeechAnalyzer` on iOS 26+ (on-device transcription).
- **Parsing:** Foundation Models with guided generation (`@Generable` expense struct).
- **Notifications:** `UNUserNotificationCenter`, local only.
- **Tests:** Swift Testing (`import Testing`, `@Test`, `#expect`). No XCTest for unit tests.
- **Dependencies:** only our own local packages in `Packages/`. No third-party packages, no servers, no analytics, no accounts.

## Project layout

The Xcode project uses the new JSON format (`Saidspend.xcodeproj/project.xcproj`) and a folder-synced `Saidspend/` group, so files added on disk are picked up automatically. Do not hand-edit `project.xcproj` unless asked.

Our own local packages live in `Packages/`:

| Package | What it holds | May import |
| --- | --- | --- |
| `MobileDesignSystem` | Text styles, colour tokens, gradients, fonts. May move to its own repo later | SwiftUI only |
| `SaidspendRepository` | Plain `Sendable` structs (`Expense`, `ExpenseCategory`, `ExpenseDraft`…) and the repository protocols | Foundation only |
| `SaidspendStoreSwiftData` | `@Model` entities, the schema, and `SwiftDataStore` (a `@ModelActor`) that implements the protocols | `SaidspendRepository`, SwiftData |

- Only `SaidspendStoreSwiftData` imports SwiftData. The app and every other module use the `SaidspendRepository` protocols and structs.
- In the app, only `App/SaidspendApp.swift` imports `SaidspendStoreSwiftData`, to create the store, wrap it in a `Repositories` object and inject it with `.environment(repositories)`. Screens read it with `@Environment(Repositories.self)`.
- No `@Query`. Screens load through the repositories and re-run their queries when `repositories.changes` reports a change.
- Packages never import app code.

Planned layout inside `Saidspend/` (create folders as features land):

```
Saidspend/
  App/             SaidspendApp, Repositories (the injected store), root navigation
  DesignSystem/    app-only brand views built on MobileDesignSystem (mic button, amount text…)
  Features/
    Home/          month tiles, chart card, today's list
    AddExpense/    manual entry form, confirm card
    Voice/         listening sheet, transcription, model parsing
    Expenses/      all expenses, detail and edit
    Categories/
    Settings/
    Onboarding/
    Developer/     debug-only screen (#if DEBUG)
  Services/        speech, model availability, notifications, CSV export
  Assets.xcassets  app icon, AccentColor
SaidspendTests/    Swift Testing target for app logic, hosted by the app (in Saidspend.xctestplan)
Packages/          MobileDesignSystem, SaidspendRepository, SaidspendStoreSwiftData (each with its own tests)
```

## Build and test

Always open `Saidspend.xcworkspace`, not the `.xcodeproj`. The workspace lists every local package as a top-level member, which is what lets Xcode see their test targets.

```sh
# Build
xcodebuild -workspace Saidspend.xcworkspace -scheme Saidspend \
  -destination 'platform=iOS Simulator,name=iPhone 17' build

# Test: runs every test target in Saidspend.xctestplan (app and all local packages)
xcodebuild -workspace Saidspend.xcworkspace -scheme Saidspend \
  -destination 'platform=iOS Simulator,name=iPhone 17' test
```

In Xcode, ⌘U on the Saidspend scheme does the same. The Test navigator also lets you run a single package, suite or test.

**Adding a new local package's tests to ⌘U:**
1. Create it in `Packages/NewPackage` and add `<FileRef location = "group:Packages/NewPackage"></FileRef>` to `Saidspend.xcworkspace/contents.xcworkspacedata`. If the app uses it, link its product to the Saidspend target, but **don't** also add it as a package dependency in `project.xcproj` (no `"packages"` entry). A package listed both in the workspace and as a project dependency shows up empty in Xcode's navigator.
2. Add the test target to `testTargets` in `Saidspend.xctestplan`, with `"containerPath" : "container:Packages/NewPackage"`. In Xcode you can do this from the test plan editor's + button instead.

The Foundation Models and speech paths only work on a real device or a simulator on a Mac with Apple Intelligence on. Everything else must build and run on any iOS 17.6 simulator.

## Code rules

**State and concurrency**
- Use `@Observable` for models and view models. No `ObservableObject`, `@Published` or `@StateObject`.
- Use async/await and structured concurrency. No Combine, no completion handlers, no `DispatchQueue`.
- Keep work that must leave the main actor explicitly `nonisolated` or in an actor. Don't scatter `@MainActor`; it is already the default.

**Availability**
- Wrap every Foundation Models and `SpeechAnalyzer` use in `if #available(iOS 26, *)` / `@available(iOS 26, *)`.
- Check `SystemLanguageModel.default.availability` at runtime and react to changes. When the model is unavailable, hide the mic (or grey it out when Apple Intelligence is off or downloading, per the spec).
- The app must be fully usable through manual entry on iOS 17.6 with no Apple Intelligence.

**SwiftData + CloudKit** (all in `SaidspendStoreSwiftData`)
- Every stored property needs a default value or must be optional. Every relationship must be optional.
- No `@Attribute(.unique)`. CloudKit does not support unique constraints.
- Store money as `Decimal` and store the ISO currency code on every expense.
- Delete rules: deleting a category moves its expenses to Other.
- Business rules (unique category names, fixed built-ins, move to Other) live in `SwiftDataStore`, behind the protocols.
- When an entity changes, add `SchemaV2` and a migration stage. Never edit `SchemaV1` entities in place once shipped.

**UI**
- Native Apple components first: Liquid Glass toolbar and circular buttons, system `Toggle`, segmented `Picker`, inset grouped `List`/`Form`, compact `DatePicker`, `.searchable`, sheets with `presentationDetents`.
- Custom styling only for brand content: headings, amounts, charts, the mic button.
- Text always goes through `.textStyle(...)` from MobileDesignSystem. Never `.font(.system(size:))` or raw `Font.custom` in views.
- Colours always come from MobileDesignSystem tokens (`.secondaryLabel`, `Color.separator`, `.accentGradient`). No hex values in views. A new token goes into the package and docs/DESIGN_SYSTEM.md, not the app's asset catalog.
- Call `DesignSystem.registerFonts()` once in `SaidspendApp.init()`.
- Support light and dark mode and Dynamic Type for every screen. Large accessibility sizes switch wide uppercase headings to normal width.
- Use `#Preview` for every view, with light and dark variants where it matters.
- Never speak back to the user. Missing info goes to a form field.
- Always show the confirm card before saving a voice expense.

**Code style**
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
- Always write the type on a variable or constant, even when Swift could infer it: `let slotStart: Date = start`, `var bars: [SpendingBar] = []`, `private(set) var hasLoaded: Bool = false`. This covers stored properties, locals, `async let` and tuple bindings. `if let` / `guard let` unwrapping is the exception.
- Never force unwrap: no `!` on optionals, no `try!`, no `as!`. Unwrap with `guard let` or `if let`, or give a default with `??`. In tests, use `try #require(...)`.
- Comments: no comment on every property, method or enum case. Put one short block above a type when it uses something unfamiliar (a lock, `AsyncStream`, an actor) or its purpose isn't obvious, saying what it does and why.

**Debug-only code**
- Developer options, feature flags, the mock parser and device simulation live behind `#if DEBUG` so they never ship.

**Strings**
- English only in v1, but write user-facing text as `String(localized:)` / `LocalizedStringKey` so the String Catalog picks it up.

**Testing**
- Swift Testing for logic: date resolution ("last Friday"), amount parsing, category fallback, CSV export, notification scheduling.
- Keep the expense parser behind a protocol so tests and the debug mock parser can replace Foundation Models.
- One `@Suite` per file, and the file is named after the suite's type (`ExpenseDraftTests.swift` holds `struct ExpenseDraftTests`). Never put two suites in one file.
- Each feature gets a Swift Testing tag (for example `extension Tag { @Tag static var home: Self }`), and that feature's suites are tagged with it, such as `@Suite("Home", .tags(.home))`. Start this with the first feature. The storage and design-system suites don't need tags.

## Working agreements

- Don't commit, push or open PRs unless Viswa asks. GitHub is not connected yet.
- Don't change build settings, bundle ID, signing or deployment targets without asking.
- Don't add third-party packages. New local packages of our own go in `Packages/`, and only after agreeing on them.
- Follow Apple's naming for text styles (largeTitle, title1, caption2 …) and colours (label, secondaryLabel, systemBackground …). Never invent names like `displayHero`.

## Git worktrees

Viswa works in the main checkout at `/Users/viswakodela/Documents/apps/Saidspend`. Agent sessions usually run in their own git worktree under `.claude/worktrees/<name>/`, each on its own `claude/<name>` branch. Worktree folders are excluded from git (`.git/info/exclude`). Only commits made inside them reach the repository, on the worktree's branch.

- Edit files only in your own worktree. Never touch the main checkout unless Viswa asks.
- When work is done, stage it (`git add`) and give the full worktree path (e.g. `<worktree>/Saidspend.xcworkspace`) so Viswa can open and try it in Xcode. Changes in a worktree don't show up in the main checkout.
- Commit only when Viswa asks, and only on the worktree's branch.
- Changes reach `mds-setup`, `main` or any other branch only when Viswa merges the worktree branch, or asks you to.
- Never push to GitHub without asking.
- After a worktree branch is merged, the worktree can be deleted. Its commits stay in the repository.
