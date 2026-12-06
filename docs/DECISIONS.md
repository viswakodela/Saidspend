# Saidspend — decisions

A short log of what was decided and why. Newest at the top of each section. Add an entry whenever direction changes. Don't rewrite old ones; mark them superseded.

## Platform and tooling

| Date | Decision | Why |
| --- | --- | --- |
| 2026-12-01 | **Every user action is a view model method named `onUserDid…`** (`onUserDidSelectRange(_:)`, `onUserDidTapSave()`). Views never set view model state directly; pickers bind through these methods. See [CODE_PATTERNS.md](CODE_PATTERNS.md). | Every action reads the same way and is easy to find and test. |
| 2026-12-01 | **iPhone and iPad.** The app stays on for iPad, but v1 only promises it runs and isn't broken there: the iPhone layouts, centred at a readable width. No iPad-specific layouts yet. Supersedes "iPhone only for v1". | Turning iPad off later is harder once people use it there. Proper iPad layouts can come after v1. |
| 2026-11-30 | **Store changes use one plain `AsyncStream` per listener, kept by `SwiftDataStore` itself.** `ChangeBroadcaster` (a lock and `.bufferingNewest(16)`) is removed, and each save sends one `Set<StoreChange>`. See [LOCAL_STORE_UPDATES.md](LOCAL_STORE_UPDATES.md). | Easiest to read: the actor already lets one caller in at a time, so no lock is needed, and one note per save stops double reloads. A change counter, NotificationCenter or a shared data object wouldn't be faster: the reload costs far more than telling the screen. |
| 2026-11-29 | **The store is injected as one `Repositories` object** (`@Observable`, read with `@Environment(Repositories.self)`), not three environment keys. | Environment keys need a default value, which meant a fake repository whose methods all crash. Inject-by-type needs no default, and SwiftUI reports a missing object itself. |
| 2026-11-29 | **Storage is split into two local packages.** `SaidspendRepository` has plain `Sendable` structs and protocols (Foundation only). `SaidspendStoreSwiftData` has the `@Model` entities and a `@ModelActor` (`SwiftDataStore`) that implements the protocols. Only the store imports SwiftData, and in the app only `SaidspendApp.swift` imports the store. See [ARCHITECTURE.md](ARCHITECTURE.md). | Swift 6 concurrency: structs can cross actors, so parsing, export and notifications can work off the main thread. It also gives a compiler-enforced boundary, simple fakes for previews and tests, and stored entities that can change apart from what screens see (CloudKit's schema can only grow). Replaces the in-app `Models/` folder. |
| 2026-11-29 | **No `@Query`.** Screens load through the repositories and listen to one change stream (`StoreChanges`). | Viswa's preference. One stream covers local saves and, later, iCloud changes. |
| 2026-11-29 | **Our own packages live in `Packages/`.** `MobileDesignSystem` moved there. | Keeps the repo root tidy as modules are added. |
| 2026-11-29 | **The category struct is `ExpenseCategory`, not `Category`.** | `Category` clashes with an Objective-C runtime type that SwiftUI and SwiftData bring in, which made the name ambiguous in every importing module. |
| 2026-11-29 | **The store file is `Saidspend.store`.** | A named store keeps clear of the `default.store` an earlier build created. |
| 2026-11-29 | **iCloud sync is off for now.** The store is local (`cloudKitDatabase: .none`), but the models already follow every CloudKit rule. | CloudKit container IDs can never be deleted, and the bundle ID is `com.viswakodela.saisspend.Saidspend` ("saisspend"). Settle the bundle ID before creating a container. |
| 2026-11-29 | **Versioned schema from day one** (`SchemaV1` plus an empty migration plan). | Changing models later becomes adding `SchemaV2` and a stage, with no unversioned store to rescue. |
| 2026-11-29 | **App tests live in `SaidspendTests`** (Swift Testing, hosted by the app) and run from `Saidspend.xctestplan` with the package tests. | One ⌘U runs everything. |
| 2026-11-28 | **Design system is its own Swift package, `MobileDesignSystem`**, kept as a local package in this repo for now. Colours are defined in code, fonts are registered by the package, and the solid accent is called `tintColor`. | Viswa wants to reuse it in other apps; it can move to its own repo once GitHub is connected. |
| 2026-11-28 | **iPhone only for v1.** macOS, visionOS and Mac Catalyst removed from the target. *The iPhone-only part is superseded on 2026-12-01: iPad is supported too.* | Focus. A Mac app may come later. |
| 2026-11-28 | **Minimum iOS 17.6.** | SwiftData needs iOS 17. Manual entry works for everyone; voice lights up on iOS 26+. |
| 2026-11-28 | **Swift 6 language mode** (Viswa will switch it from 5.0), MainActor default isolation, approachable concurrency. | Strict concurrency from day one is cheaper than migrating later. |
| 2026-11-28 | **No third-party packages, no servers.** SwiftUI, SwiftData + CloudKit, Swift Charts, Speech, Foundation Models, local notifications. | Privacy story ("nothing leaves the phone") and less to maintain. |
| 2026-11-28 | **@Observable, async/await, Swift Testing.** | Modern Apple stack. |
| 2026-11-28 | **Developer screen behind `#if DEBUG`** with feature flags (for example toggling the local model). | Test every state without shipping the tools. |
| 2026-11-28 | **Code lives in Viswa's local folder**; GitHub not connected yet. Don't commit or push unless asked. | Viswa has a GitHub issue to sort out. |

## Product

| Date | Decision | Why |
| --- | --- | --- |
| 2026-12-01 | **All expenses has a month strip:** a row of pills under the search bar (All · Nov · Oct · …, newest first) that scrolls sideways, with the chosen month in the top bar. It replaces the Week / Month / All control. Only All expenses gets it; Home always shows the current month, and Categories reaches past months by opening All expenses. | Nothing else lets someone see a past month's expenses or total. Every month is visible and one tap away, which beat a title menu (fewer taps) and a ‹ › stepper (slow to go far back). It's a custom component, unlike the native menu. |
| 2026-12-01 | **"All" fetches every expense at once (`allExpenses()`), with no paging, in v1.** Check it with about 20,000 sample expenses from developer mode when All expenses is built; add paging only if it stutters. | Even heavy use stays under 20,000 small records in 5 years. The fetch runs off the main thread, and `List` only draws visible rows. Paging adds real complexity. |
| 2026-12-01 | **The donut shows at most six slices, largest first, with Other always last.** With more than six categories, the five largest stay and the rest join Other. | The palette has six colours. Other is a catch-all, so it shouldn't lead the legend even when it's the biggest. |
| 2026-12-01 | **The chart switcher Home (`Main` on the canvas) is the real Home.** The donut and trend Home artboards are references only. | It's the one that was built. |
| 2026-12-01 | **Analytics compares month against month from the first month.** Comparing with the same month last year, and the prediction notification, turn on only once there are 12 full months of expenses. | There's no import, so every user starts at zero. The screen should still be useful in the first year. |
| 2026-12-01 | **Analytics compares only months recorded in the same currency.** A month mostly in another currency is left out, with a short note. No conversion. To revisit after v1. | Exchange rates need the internet or a table that goes stale. |
| 2026-11-30 | **Voice is forced off until the voice flow is built.** `SystemLanguageModelAvailability.forceUnavailable` defaults to true, so every device shows Home's manual-only "Add expense" button. The real check (`SystemLanguageModel.default.availability`) is in place behind it. | Lets Home and Manual entry ship and be tried before speech and parsing exist. Turning voice on is one flag. |
| 2026-11-30 | **Amount and what are both required to save; where and notes are optional.** Date and category are required but always have a value (today, Other). Manual entry keeps Save disabled until both are filled in, rather than asking "Save without details?". | An expense with an amount and no name, or a name and no amount, isn't useful in the list. Disabling Save is quieter than an alert and matches "missing info goes to a form field". |
| 2026-11-30 | **Swiping a sheet with unsaved input asks before discarding** (`.blocksDismiss` in MobileDesignSystem, a small UIKit bridge to `presentationControllerDidAttemptToDismiss`). | SwiftUI can block the swipe but can't tell the screen it happened; Apple's own apps ask at that moment. |
| 2026-11-29 | **Home lists recent expenses, not only today's:** the 3 most recent days with expenses this month (plus this week's days in last month), every expense of those days, day headings TODAY / YESTERDAY / date, a heading naming the period reached, home-currency totals, tap to edit and swipe to delete. Nothing this month shows a dashed empty card. Replaces the today-only list and an earlier today → week → month fallback. | Most people don't log every day, so a today-only list would be empty most of the time. A strict fallback hid yesterday as soon as one thing was logged today. Keeping to this month matches the title, tiles and chart. |
| 2026-11-29 | **`updatedAt` is set only when the user edits an expense.** It's empty for a new expense, and moving expenses to Other after a category is deleted doesn't set it. | It answers "has the user edited this?" honestly. Anything needing a last-changed time can use `updatedAt ?? createdAt`. |
| 2026-11-29 | **Unsaved expenses are `ExpenseDraft`s** (voice confirm card, manual entry, edit screen). Only the amount is required to save, and it must be more than zero. An empty title shows the category name. *The required-fields part is superseded on 2026-11-30: amount and what are both required.* | A saved `Expense` is always complete; the draft is where fields can still be empty. The spec only names the amount as required. |
| 2026-11-29 | **An `Expense` carries a copy of its category.** A stored expense with no category is shown as Other. | Every list row needs the name and icon. The change stream refreshes copies after a rename. |
| 2026-11-29 | **Totals are per currency** (`dailyTotals` / `categoryTotals` take a currency code). | Expenses saved in another region aren't mixed into this month's numbers. |
| 2026-11-29 | **Possible duplicate:** same amount, currency and place (ignoring case), saved within the last 5 minutes. | PRODUCT.md says "within a few minutes". |
| 2026-11-29 | **Expenses store a date only, no time of day.** `createdAt` records when one was added (shown as "Added by voice · Nov 28, 6:41 PM"). | The designs only show dates. Revisit if a screen needs times. |
| 2026-11-29 | **Categories are recognised by an SF Symbol. Colours stay by rank, as designed:** the biggest category gets the accent and the rest get the `chart2`–`chart6` greys. No per-category colour. | Symbols work in light and dark, at small sizes and for colour-blind users, and keep the minimal look. Per-category colours would need a new palette designed first; a `colour` field can still be added before release. |
| 2026-11-29 | **Built-in categories can't be renamed or deleted. Custom ones can.** Category names are unique ignoring case. Other always sorts last. | PRODUCT.md says users can rename and delete "their own". Fixed built-ins keep charts and the model's category list stable. |
| 2026-11-29 | **Built-ins are identified by a fixed key, not their name.** On launch, duplicate built-ins are merged into the oldest one. | When iCloud sync is on, every device seeds the defaults, so duplicates arrive through sync. |
| 2026-11-28 | **Name: Saidspend.** | Viswa's final pick (briefly Murmur). Domains and trademark not checked yet. |
| 2026-11-28 | **Manual entry is always available and is the default.** The mic shows only on iOS 26+ with Apple Intelligence available. | Every user can use the app; voice is a bonus where the model exists. |
| 2026-11-28 | **Always show a confirm card before saving.** | The model can be wrong; the user stays in control. |
| 2026-11-28 | **Missing info goes to a form field. The app never speaks back.** | Quieter, faster and more predictable than a voice dialogue. |
| 2026-11-28 | **Local currency** from the device locale, stored per expense. Designs show dollars for now. | Works anywhere; old totals stay right if the region changes. |
| 2026-11-28 | **Fixed categories plus user-created ones.** Notes field. No maps. | Enough structure for charts without a setup step. |
| 2026-11-28 | **Keep the Home chart switcher** (bars, donut, trend). Opens on bars + Month and remembers the last choice. | Viswa liked all three views. |
| 2026-11-28 | **Listening is a swipe-down bottom sheet.** Swiping down stops listening. | Feels native and is easy to cancel. |
| 2026-11-28 | **Three onboarding screens. Local notifications only.** | No server needed. |
| 2026-11-28 | **Accepted the suggested edge-case defaults:** iCloud sync, CSV export, undo toast on delete, English only, expenses only (no income) for v1, and the rest listed in [PRODUCT.md](PRODUCT.md). | Sensible defaults; revisit after v1. |
| 2026-11-28 | **Deferred:** budgets, recurring expenses, paywall (app is free). | Keep v1 small. |

## Voice

Edge cases settled before building the voice flow. Each takes the suggested answer by default; change any of them by adding a new entry.

| Date | Decision | Why |
| --- | --- | --- |
| 2026-12-06 | **The model picks out the raw words; Swift code works out the values.** For each expense the model returns the phrases as spoken (amount `"forty-two fifty"` or `"$42.50"`, date `"on Tuesday"`, category `"dinner"`). Our code turns them into a `Decimal`, a `Date` and one of the user's categories. | The small on-device model is good at finding words but unreliable with dates and arithmetic, and the user's categories change. Our code can be tested and fixed. The date phrase also gives the confirm card's "Date from 'on Tuesday'" line. |
| 2026-12-06 | **Voice is one sheet that changes step**: Listening, Understanding, then Confirm or "Didn't catch that". It grows taller for Confirm instead of closing and opening a second sheet. | No gap or re-slide between steps. Chaining sheets in SwiftUI is fiddly and prone to timing bugs. |
| 2026-12-06 | **Voice always works with a list of expenses.** The parser returns a list, and the confirm step holds a list of drafts; one expense is a list of one. How several confirm cards look is still open (open question 25). | Saying several expenses at once is wanted. Going from one to many later would mean reworking the parser, view model, confirm step and tests. |
| 2026-12-06 | **Speech-to-text and the expense parser sit behind small protocols, each with a fake.** Only the real implementations use `SpeechAnalyzer` and Foundation Models, inside `@available(iOS 26, *)`. The rule-based mock parser from Developer mode is one of the fakes. | The voice flow builds, previews and tests on any simulator and on iOS 17.6, and the availability checks stay in two places. |
| 2026-12-06 | **The speech language pack not being on the phone yet** (first use, or offline) shows the "Voice is getting ready" screen. | On-device speech needs its own download, separate from Apple Intelligence. One "not ready" screen covers both. |
| 2026-12-06 | **Silence:** about 5 seconds with no words at all shows "Didn't catch that". About 5 seconds of silence after some words stops listening and goes to the confirm card. | People pause after they finish speaking. That pause means "done", not "failed". |
| 2026-12-06 | **Tapping Stop before any words** shows "Didn't catch that". | There's nothing to put on a confirm card. |
| 2026-12-06 | **Listening stops by itself after about 60 seconds** and goes to the confirm card. | A long ramble would overflow the on-device model's context window, and real expenses take a few seconds to say. |
| 2026-12-06 | **"Type instead" while listening drops the transcript** and opens a blank Manual entry. | Manual entry has no "you said" area, and a half-spoken sentence rarely maps cleanly onto the form. |
| 2026-12-06 | **Swiping the Listening sheet down always cancels without asking**, even after words were heard. | The spec makes swipe-down the cancel gesture, and nothing has been saved yet. |
| 2026-12-06 | **Audio interruptions other than calls** (Siri, an alarm, another app taking the mic, headphones connecting or disconnecting) are treated like a call: keep the transcript and go to the confirm card. | One rule for every interruption, and the user never loses what they said. |
| 2026-12-06 | **Microphone blocked by parental controls or device management** shows the "Microphone is off" screen without Open Settings. First-time permission prompts appear over the Listening sheet. | Open Settings can't fix a restriction, so the button would be a dead end. |
| 2026-12-06 | **A phone or Apple Intelligence language the model doesn't support** hides the mic, the same as the model being unavailable. | English only in v1. Manual entry still works. |
| 2026-12-06 | **Spoken amounts are checked against a fixed set of test sentences** ("forty-two fifty", "twenty bucks", "1.5k", no amount) before voice turns on. | "Forty-two fifty" could be $42.50 or $4,250. The set makes the model's behaviour visible and repeatable. |
| 2026-12-06 | **Refunds or income said aloud** open the confirm card with the amount empty. | Expenses only in v1. An empty amount makes the user decide, and the app never speaks back. |
| 2026-12-06 | **A spoken category that doesn't exist** (or one the model makes up) becomes Other, and the spoken word goes into Notes. | Never creates categories by accident, and the word isn't lost. |
| 2026-12-06 | **Dates without a year, or a weekday that is today** ("December 30" said in January, "last Tuesday" on a Tuesday) resolve to the most recent past date. | Expenses are almost always logged after they happen. Matches "last Friday means the most recent Friday". |
| 2026-12-06 | **Details the model fills in that nobody said** (such as a place) are accepted. The confirm card is where the user catches them. | The confirm card always shows before saving, which already covers model mistakes. |
| 2026-12-06 | **"Understanding…" can be cancelled by swiping down.** After about 10 seconds the app stops waiting and opens the confirm card with the transcript in What. Settles open question 21: the Listening sheet shows "Understanding…" while the model works. | Never a dead end, matching the model-failure rule. |
| 2026-12-06 | **The confirm card has a small mic button to say it again.** | Re-recording is faster than fixing every field by hand. |
| 2026-12-06 | **Swiping the confirm card down after an edit asks "Discard this expense?"**, the same as Manual entry. | One rule for every expense sheet. |
| 2026-12-06 | **A confirm card lost because the app was closed in the background isn't restored** in v1. | Rare, and restoring it means storing unsaved drafts. |
| 2026-12-06 | **"Today" is when the user started speaking**, so a sentence begun at 11:59 PM keeps that day even if the card shows after midnight. | The user means the day they were speaking in. |
| 2026-12-06 | **A second tap on the mic while a session is starting is ignored** by the view model. | Prevents two listening sessions at once. |
| 2026-12-06 | **Settles open question 20:** with Apple Intelligence off or downloading, Home shows the mic at reduced opacity, and tapping it opens "Voice is getting ready". | Tells people voice exists and why it isn't ready, instead of hiding it. |

## Design

| Date | Decision | Why |
| --- | --- | --- |
| 2026-11-28 | **Brand colour: Dusk gradient** (lavender, rose, peach), used sparingly. Ocean, Sorbet, Rosé and Mist kept on the canvas for reference. | Rejected mint and solid pink. Viswa prefers minimal over bold. |
| 2026-11-28 | **Native Apple components first** (Liquid Glass buttons, system toggles, segmented controls, grouped lists). Brand style only for mic, charts, amounts, headings. | Feels at home on iOS and gets accessibility for free. |
| 2026-11-28 | **Fonts:** Archivo Expanded for titles and amounts, JetBrains Mono for `caption2` labels, SF Pro for everything else. | Brand character where it shows; SF where people read, for Dynamic Type and native control matching. |
| 2026-11-28 | **Text styles use Apple's names** (largeTitle, title1–3, headline, body, callout, subheadline, footnote, caption1, caption2) through `AppTextStyle` with `.textStyle()` / `.textDesign()`. | Viswa's pattern from another project; names map to Dynamic Type. Custom names like `displayHero` are not allowed. |
| 2026-11-28 | **42 Apple-named colour tokens**, one warm secondary grey, #1C1C1E dark cards. | Straight mapping to SwiftUI and asset-catalog symbols. |
| 2026-11-28 | **Light and dark mode always.** When trying a new theme, show one screen first, not all. | Viswa's working preference. |
