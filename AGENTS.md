# Saidspend — agent brief

Saidspend is a native iOS expense tracker. The headline feature is adding an expense by speaking: speech is transcribed on the device and Apple's on-device model (Foundation Models) turns it into a structured expense. No expense data or audio ever leaves the phone. Manual entry is always available and is the default.

This file is the single source of truth for AI coding tools. `CLAUDE.md` only points here.

## Read these first

| File | What it holds |
| --- | --- |
| [docs/PRODUCT.md](docs/PRODUCT.md) | Full product spec: flows, screens, edge cases, data, settings, developer mode |
| [docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md) | Text styles, colour tokens, gradient, components, links to the design canvas and Inspect page |
| [docs/CODE_PATTERNS.md](docs/CODE_PATTERNS.md) | How to build a feature: view and view model naming, dependency injection, loading, navigation, strings, previews, tests |
| [docs/CODE_STYLE.md](docs/CODE_STYLE.md) | How Swift is written: formatting, explicit types, optionals, `self.`, member order with MARKs, design tokens, comments |
| [docs/TESTING.md](docs/TESTING.md) | How tests are written: Swift Testing, one suite per file, feature tags, `makeSUT()` / `sut`, testing view models and the store |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Modules, dependency rules, and how storage works (repositories, store, change stream, iCloud) |
| [docs/LOCAL_STORE_UPDATES.md](docs/LOCAL_STORE_UPDATES.md) | How screens learn that stored data changed and refresh without `@Query`, and the rules for new screens, store writes and entities |
| [docs/DECISIONS.md](docs/DECISIONS.md) | What was decided and why. Check here before changing direction |
| [docs/VOICE.md](docs/VOICE.md) | Voice flow decisions: how it's built, and every edge case settled before building it |
| [docs/OPEN_QUESTIONS.md](docs/OPEN_QUESTIONS.md) | Design gaps still to settle, grouped by screen. Check the screen's section before building it |

The [design canvas](https://claude.ai/artifact/Eui8kysapj6oq6eT3TfQk7) holds every screen. Read a screen's artboard (`project/<Screen>.dc.html`) before building or changing it, and match it.

If code and docs disagree, ask. Do not silently pick one.

## Stack

- **Platform:** iPhone and iPad for v1 (iPad runs the iPhone layouts at a readable width). Minimum iOS 17.6. Voice features need iOS 26+ with Apple Intelligence.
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
| `SaidspendModels` | Plain `Sendable` structs (`Expense`, `ExpenseCategory`, `ExpenseDraft`…) and their texts | Foundation only |
| `SaidspendRepository` | The repository protocols, and `Repositories`, which holds the injected store | `SaidspendModels`, Foundation, Observation |
| `SaidspendShared` | Code with no views that more than one feature uses: deleting with Undo, dates, upcoming expenses, expenses by day, money formatting, what the expense form reads from a draft, names of expenses and repeats, and the texts they share | `SaidspendModels`, `SaidspendRepository`, Foundation |
| `CoreNavigation` | `Router`, the tabs, every tab's list of screens (`HomeRoute`) and the list of add-expense sheets. No views | Foundation, Observation |
| `CoreVoice` | Listening, picking out the words for each expense, reading spoken amounts, dates and currencies, and whether voice is available. No views | Apple's speech, audio and Foundation Models frameworks only |
| `SaidspendPreviews` | Sample data, `PreviewStoreView` and the in-memory `Repositories`, for previews and tests. All inside `#if DEBUG` | `MobileDesignSystem`, `SaidspendModels`, `SaidspendRepository`, `SaidspendStoreSwiftData`, SwiftUI |
| `SaidspendSharedUI` | Views that more than one feature shows: the expense row, the messages and questions when deleting | `MobileDesignSystem`, `SaidspendModels`, `SaidspendShared`, SwiftUI |
| `SaidspendStoreSwiftData` | `@Model` entities, the schema, and `SwiftDataStore` (a `@ModelActor`) that implements the protocols | `SaidspendModels`, `SaidspendRepository`, SwiftData |
| `SaidspendTestSupport` | Every test tag. Only test targets import it | Testing |

- Only `SaidspendStoreSwiftData` imports SwiftData. The app and every other module use the `SaidspendRepository` protocols and the `SaidspendModels` structs.
- Only `App/SaidspendApp.swift` and `SaidspendPreviews` import `SaidspendStoreSwiftData`. The app does it to create the store, wrap it in a `Repositories` object and inject it with `.environment(repositories)`. Screens read it with `@Environment(Repositories.self)`.
- No `@Query`. Screens load through the repositories and re-run their queries when `repositories.changes` reports a change.
- Packages never import app code.
- A Core package imports only Apple's frameworks, never our own packages. Its tests may import `SaidspendTestSupport`.

Planned layout inside `Saidspend/` (create folders as features land):

```
Saidspend/
  App/             SaidspendApp (creates the store), root navigation
  Features/
    Home/          month tiles, chart card, today's list, mic button
    AddExpense/    manual entry form, confirm card
    Voice/         listening sheet and its view model
    Expenses/      all expenses, detail and edit
    Categories/
    Repeating/     every expense that repeats, and stopping one
    Settings/
    Onboarding/    the two screens before Home: how adding works, privacy
    Developer/     debug-only screen (#if DEBUG)
  Services/        whether onboarding was seen, notifications, CSV export
  Assets.xcassets  app icon, AccentColor
SaidspendTests/    Swift Testing target for app logic, hosted by the app (in Saidspend.xctestplan)
Packages/          MobileDesignSystem, SaidspendModels, SaidspendRepository, SaidspendShared, SaidspendStoreSwiftData (each with its own tests)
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

In Xcode, ⌘U on the Saidspend scheme does the same. GitHub Actions runs the same test command on every pull request into `main` and every push to `main` ([.github/workflows/ci.yml](.github/workflows/ci.yml)), on the `xcode-27` runner with Xcode 27.2. The Test navigator also lets you run a single package, suite or test.

**Before calling code work done, committing, pushing or opening a PR**, run the full Test command above and report the result, following [.agents/skills/sps-build-verify/SKILL.md](.agents/skills/sps-build-verify/SKILL.md). Agent skills live in `.agents/skills/`; `.claude/skills/` links to them so Claude Code loads them too. Add a new skill the same way: the folder in `.agents/skills/`, a link in `.claude/skills/`.

**Adding a new local package's tests to ⌘U:**
1. Create it in `Packages/NewPackage` and add `<FileRef location = "group:Packages/NewPackage"></FileRef>` to `Saidspend.xcworkspace/contents.xcworkspacedata`. If the app uses it, link its product to the Saidspend target, but **don't** also add it as a package dependency in `project.xcproj` (no `"packages"` entry). A package listed both in the workspace and as a project dependency shows up empty in Xcode's navigator.
2. Add the test target to `testTargets` in `Saidspend.xctestplan`, with `"containerPath" : "container:Packages/NewPackage"`. In Xcode you can do this from the test plan editor's + button instead.

The Foundation Models and speech paths only work on a real device or a simulator on a Mac with Apple Intelligence on. Everything else must build and run on any iOS 17.6 simulator.

## Code rules

**State and concurrency**
- Use `@Observable` for models and view models. No `ObservableObject`, `@Published` or `@StateObject`.
- Use async/await and structured concurrency. No Combine, no completion handlers, no `DispatchQueue`.
- Keep work that must leave the main actor explicitly `nonisolated` or in an actor. Don't scatter `@MainActor`; it is already the default.
- A Claude Code hook ([check-swift-rules.py](.claude/hooks/check-swift-rules.py)) checks new Swift for GCD, `ObservableObject`, UIKit and app types named `Store`. For a real exception, end the line with `// rule-ok: <reason>`. Never add one just to silence the hook.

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
- All formatting and line-level rules (explicit types, no force unwraps, `guard` for early exit, `self.` only when required, member order with MARKs, design tokens, comments) are in [docs/CODE_STYLE.md](docs/CODE_STYLE.md).

**Debug-only code**
- Developer options, feature flags, the mock parser and device simulation live behind `#if DEBUG` so they never ship.

**Strings**
- English only in v1, but write user-facing text as `String(localized:)` / `LocalizedStringKey` so the String Catalog picks it up.

**Testing**
- All testing rules (framework, files and tags, naming the object under test `sut`, how to test view models and the store) are in [docs/TESTING.md](docs/TESTING.md).

## Working agreements

- Once Viswa OKs a piece of work, that covers committing it, pushing its branch and opening the PR. Don't ask again for each step. Ask before starting work that hasn't been agreed. Viswa does the merging.
- At most four PRs wait for Viswa's review at a time. Check how many are open before opening another.
- If a tool's own permission check blocks a push, don't work around it. Report what was blocked.
- **Name branches `<type>/<short-description>`** after the work, in lowercase with hyphens: `feature/voice-categories`, `fix/sheet-background`. Types in use: `feature`, `fix`, `refactor`, `tests`, `docs`, `ci`, `revert`. Never push or open a PR from an auto-generated name such as `claude/kind-ptolemy-2k1b0p`. If a tool or session starts you on one, create a properly named branch before the first push. That holds even when its setup names the generated branch: push the properly named one.
- A PR description fills in [.github/pull_request_template.md](.github/pull_request_template.md) and nothing more: short What bullets, one Testing line, Screenshots only when a screen changes. Keep it short.
- Don't change build settings, bundle ID, signing or deployment targets without asking.
- Don't add third-party packages. New local packages of our own go in `Packages/`, and only after agreeing on them.
- Follow Apple's naming for text styles (largeTitle, title1, caption2 …) and colours (label, secondaryLabel, systemBackground …). Never invent names like `displayHero`.

## Catch up first, then keep the status page current

Work happens in several apps (Claude, VS Code, Xcode), and none of them can see the others' chats. Git and GitHub are the shared record.

**At the start of a session, and before each new ticket:**
1. `git fetch`, then look at what merged to `main`, the open PRs and the open issues.
2. Look for work that isn't on GitHub yet: `git status`, local branches ahead of `main`, `git stash list` and `git worktree list`.
3. If `PROGRESS.md` exists in this checkout, read it. It says where the project stands, what's next, and which issues are in progress, to do or done, as of its last update ([sps-handoff](.agents/skills/sps-handoff/SKILL.md)). If GitHub disagrees with it, trust GitHub.
4. Say in a line or two what changed. Ask about anything git can't explain. Never overwrite, stash or tidy uncommitted work you didn't make.

**While working:** one branch per ticket, started from an up-to-date `main`, and used in only one app at a time. Put "Closes #N" in the PR.

**After a ticket merges:** update [Where Saidspend stands](https://claude.ai/artifact/133rSmeR9PkJfx5rZcWCbG), the page that shows every screen as built or design only. Update the screens, the history, what's left, and the PR and commit in its header. Always use this same page. If your tool can't edit it, say it's out of date; the next session that can edit it catches up from the commit in its header.

## Git worktrees

Viswa works in the main checkout, the first entry in `git worktree list`. Agent sessions usually run in their own git worktree under `.claude/worktrees/<name>/`, each on its own `claude/<name>` branch. That name is only for local work: rename the branch to match [Working agreements](#working-agreements) before pushing it. Worktree folders are excluded from git (`.git/info/exclude`). Only commits made inside them reach the repository, on the worktree's branch.

- Edit files only in your own worktree. Never touch the main checkout unless Viswa asks.
- When work is done, stage it (`git add`) and give the full worktree path (e.g. `<worktree>/Saidspend.xcworkspace`) so Viswa can open and try it in Xcode. Changes in a worktree don't show up in the main checkout.
- Commit agreed work only on the worktree's branch.
- Changes reach `mds-setup`, `main` or any other branch only when Viswa merges the worktree branch, or asks you to.
- Push agreed work without asking again, under a properly named branch ([Working agreements](#working-agreements)).
- After a worktree branch is merged, the worktree can be deleted. Its commits stay in the repository.
