# Saidspend — product spec

Source: [Product prompt](https://claude.ai/artifact/8tKFoSaUJC8Nv14dJjhTFN) (copied 2026-11-28). Visual details live in [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md); the reasons behind choices live in [DECISIONS.md](DECISIONS.md).

Saidspend is a native iOS expense tracker in Swift and SwiftUI. Its main feature is adding expenses by speaking, with all language understanding done on the device by Apple's built-in model (the Foundation Models framework that powers Apple Intelligence). No expense data or audio leaves the phone.

## Voice flow

1. The user taps the microphone button and says an expense in plain words, for example "Spent forty-two fifty on dinner at Sakura Sushi on Tuesday."
2. Speech is transcribed on the device, and the live transcript is shown while they speak.
3. The on-device model turns the transcript into a structured expense: **what** (a short title), **amount**, **where** (plain-text place or merchant), **date** and **category**. The user can also add **notes**.
4. Dates: an exact date ("November 3") or a relative one ("yesterday", "on Tuesday", "last Friday") is resolved against today in the user's time zone. No date spoken means today.
5. The app **always** shows a confirm card before saving. It shows every parsed field, lets the user edit any of them, and shows where the date came from (for example "from 'on Tuesday'"). Nothing is saved until the user taps Save. The user can also discard.
6. If a required detail (the amount or what) is missing, the confirm card highlights the empty field and asks the user to type it. The app never speaks back.

## Manual entry

Always available and the default way to add an expense. A form with amount, what, where, date (Today, Yesterday, or a date picker), category and notes.

Required fields, the same for manual entry, the voice confirm card and edit:

- **Amount** (more than zero) and **what** are both required. One without the other can't be saved, so Save stays disabled until both are filled in. What's placeholder reads "Required".
- **Date** and **category** are required but always have a value: date starts as today and category as Other.
- **Where** and **notes** are optional. Their placeholders read "Optional".
- **Repeat** starts as Never. The choices are every week, every 2 weeks, every month, every 3 months and every year. Picking one shows **Ends**: Never, or on a date, which starts a year after the expense and can't be before it. The voice confirm card doesn't have these rows.

Leaving the sheet:

- Swiping the sheet down closes it while nothing has been entered.
- Once anything differs from how the sheet opened, swiping down keeps it open and asks "Discard this expense?" with Discard and Keep Editing.

## Device support

- iOS 26 or later with Apple Intelligence available and on, and English as the first language: show the microphone button alongside manual entry.
- The same phone with Apple Intelligence off or still downloading: show the microphone dimmed. Tapping it explains why.
- Any other device: hide the microphone completely and show only manual entry. Check model availability at runtime and update the UI if it changes.
- Manual-only devices need iOS 17.6 or later (SwiftData).

## Currency

Use the user's local currency and number formatting from the device locale. Spoken amounts in words ("forty-two fifty") must be understood. Store amounts as `Decimal`, and store the currency code on every expense.

## Categories

Default list: Food & Dining, Groceries, Transport, Shopping, Bills & Utilities, Entertainment, Health, Travel, Other. Users can create, change (name and symbol) and delete their own. No two categories can have the same name ([rules](DECISIONS.md)). The model picks from the full list (custom ones included), and the user can change it on the confirm card. Deleting a category moves its expenses to Other.

## Screens

- **Home:** month summary tiles, a spending chart with an in-card chart switcher, a recent expenses list, a manual-add button, and the mic button where supported. Settings sits in a Liquid Glass toolbar above the large month title. Moving down the list slides the tab bar away and shrinks the mic button to a circle at the right edge; moving back up brings both back. This needs iOS 18, and the bars stay put on a wide iPad and with VoiceOver on.
- **Home's recent expenses** list every expense of this month up to today, newest day first:
  - Days come from this month, plus any days of this week that fall in last month. Future-dated expenses show in Upcoming until their day.
  - **Upcoming** sits above the list when there are expenses due in the rest of this month, or in the next 7 days if that reaches further: soonest first, each with its date (and the year when it isn't this year), and with its own total. They count in no other total or chart until their day.
  - There is no limit on days or rows. "See all expenses" under the list opens All expenses. It shows only when more than 3 days, up to today and in any month, have expenses.
  - Day headings read "TODAY", "YESTERDAY", then "THU, NOV 26", each with that day's total.
  - The heading names the period the listed days reach: TODAY if only today shows, THIS WEEK if every day is in this week, otherwise THIS MONTH. Its detail is the count and total of the whole list ("THIS WEEK · 5 EXPENSES · $133.48"), so the total matches the tile for that period.
  - Rows show their own currency. Totals count only the device currency, like the tiles, with a "+ €12.00" note when other currencies are left out.
  - Tap a row to open expense detail. Swipe a row left to delete it, in Upcoming too, with the Undo message above the add buttons. On iOS 26 and older, press and hold it instead. If that empties a day, its heading goes too.
  - The chart's Week / Month / Year picker changes only the chart, never the list.
  - Nothing this month (future-dated ones don't count): "THIS MONTH · 0 EXPENSES" and a dashed card: "Nothing in November yet. Expenses you add this month show up here. Say one, or tap + to type it." The chart shows empty bars, with no message of its own.
- **Home variants:** no Apple Intelligence (manual only) and first launch (empty).
- **Listening:** live transcript, waveform, example phrases, a finish button and "Type instead". Shown as a bottom sheet over Home; swiping it down stops listening and speech-to-text.
- **Didn't catch that:** sheet after about 5 seconds of silence, with Try again and Type instead.
- **Confirm:** bottom sheet over Home showing what the user said on a glass card above it, including a version with the amount missing.
- **Manual entry** form.
- **All expenses:** grouped by day, with search, a row of month pills under the "Expenses" heading and a category filter. The pills are All, then every month from this one back to the oldest expense, newest first. A month with no expenses still has a pill, and picking it says there are none. A month in another year shows the year ("Dec 2025"). Picking one changes the list, the total and the title at the top. The pills hide while searching. Opens on the current month. This month and All have Upcoming at the top, showing every future-dated expense; past months don't. All loads one month at a time as you scroll, and its total covers every month. Opens from "See all expenses" on Home. Day headings read "Today · Sat, Nov 28", then "Fri, Nov 27", each with that day's total. A month with no expenses shows the same dashed card as Home, without the hint about adding one. Swipe a row left to delete it on iOS 27 and later; on older versions, press and hold it. The system search bar is at the top, above the "Expenses" heading. The filter button at the top right opens a menu of categories. Picking one shows only that category in the list, the totals and the search, and fills in the button. Search looks through all months, by what was bought, the place and the notes. Days from another year show the year.
- **Expense detail and edit:** opens from a row on Home or All expenses, and Back returns there. The name, category and amount sit above the fields, and every field can be changed in place.
  - "Save changes" saves and goes back. It stays above the keyboard.
  - Going back with unsaved changes asks "Discard changes?" with Discard and Keep Editing.
  - The trash button at the top right deletes the expense and goes back, and the list it was opened from shows "Expense deleted" with Undo. Unsaved changes are dropped. If deleting fails, the screen stays open and an alert says so.
  - Repeat and Ends can be changed here too. That asks first and always applies to this one and all later ones. Setting Repeat to Never asks "Stop repeating Rent?" and keeps what's already saved. Turning Repeat on for an old expense starts from the next date, and a note under the fields says so.
  - An expense that repeats asks before saving a change or deleting: only this one, or this and all later ones. Before saving, the message lists the later ones that would change, or says where they move when the date moved.
  - An expense added by voice shows the original spoken words and when it was added. A typed one shows only the date it was added.
- **Categories:** opens from Settings. The built-in ones come first, then "Yours", each with its symbol and its total this month, up to today and in the device currency. One with nothing spent shows zero. New Category… under "Yours" opens the same sheet as the form's Category menu. Tapping one of your own opens the same sheet, filled in, to change its name or symbol; built-in rows do nothing and have no arrow. Swiping one of your own shows Delete, which asks first and says how many expenses will move to Other. A line under "Yours" says you can swipe. Where voice is on and ready, a line says the on-device model sorts into your own categories too.
- **Settings** and **Developer options** (debug builds only).
- **Error screens:** microphone permission off; Apple Intelligence off or still downloading.
- **Onboarding:** two screens for now, before Home. The reminders screen comes with reminders.

## Chart

Spending over time on Home with week, month and year ranges. An in-card switcher between three charts:

- Daily bars (today's bar in the accent gradient)
- Donut by category
- Cumulative line compared with last month

Home opens on daily bars with the Month range and remembers the user's last chart and range.

## Onboarding and reminders

Two screens show before Home the first time the app opens, also for people who already had the app before onboarding was added. Swipe or tap Continue to move on.

1. **How adding an expense works**, with an example. It follows what voice can do on the phone, and changes if that changes while it's open:
   - Voice ready: say it.
   - Apple Intelligence off or downloading: the same, with a line saying when the mic turns on.
   - No voice: a typed example.
2. **Privacy:** no account, no Saidspend server, local currency. Without voice, the first card is about tracking instead of Apple Intelligence.

Skip (first screen only) or Get started opens Home, and onboarding never shows again, not even after Delete All Data. Closing the app before that shows it again. It asks for no permissions: the mic asks on its first use.

A third screen, for reminders, comes when reminders are built, and notification permission is asked then.

All notifications are local (`UNUserNotificationCenter`), no server:

- Daily reminder, default 8:00 PM
- Weekly summary, Sundays at 7:00 PM
- Month-end recap, last day of the month at 7:00 PM

All three are off until the user turns them on.

Wording stays general ("Anything to log today?") because content is fixed at scheduling time. `ReminderScheduler` sets them again when settings change and when the app opens. The daily one is set 30 days ahead and the month-end one 12 months ahead, which stays under iOS's limit of 64 waiting notifications. After 30 days without opening the app, the daily one stops.

## Voice and model edge cases

- **Microphone permission denied:** explanation screen with Open Settings and Type it instead. Manual entry always works.
- **Apple Intelligence off or model downloading:** mic greyed out. Tapping it explains why and offers manual entry.
- **No speech for about 5 seconds:** stop listening and show "Didn't catch that".
- **Model refuses (guardrail), times out or can't parse:** never a dead end. Open the confirm card with the raw transcript in What and other fields empty.
- **Two expenses in one sentence:** two confirm cards in one scrolling sheet. Each can be edited or removed, and "Save 2 expenses" saves them all.
- **Expenses only in v1:** no refunds or income.
- **Foreign currency spoken:** save in local currency without converting, and add a note with the spoken amount and currency.
- **Future dates:** allowed, with a grey line under the fields: "This date is in the future. You can still save it." The same on Manual entry and the voice confirm card. "Last Friday" means the most recent Friday.
- **Phone call or leaving the app while listening:** keep the transcript and go to the confirm card.
- **English only** in v1.
- **Possible duplicate** (same amount and place saved in the last 5 minutes): the confirm card has a grey line under the fields, "This looks like an expense you just saved. You can still save it."

## Data

- iCloud sync through SwiftData with CloudKit, using the user's own iCloud. No server or account.
- Export to CSV from Settings.
- Deleting an expense shows "Expense deleted" with Undo for 5 seconds instead of a confirm dialog. An expense that repeats asks first, and Undo then brings back everything that delete removed. Undo brings back only the last delete. With VoiceOver on, the message stays until it's used or dismissed.
- Deleting a category asks first, then moves its expenses to Other, and the ones that repeat. There's no Undo.
- Delete All Data in Settings asks first, then deletes every expense, every repeating expense and the user's own categories. The built-in categories and the settings stay. There's no Undo. If it fails, an alert says so.
- Currency code stored on every expense so old totals stay correct if the region changes.

## Settings

Opens from the gear at the top right of Home. A part shows only once it's built, so no row leads nowhere. Built so far: Voice, Categories, Repeating, Currency, Data and About.

- **Voice:** whether Apple Intelligence is ready, a Voice input switch and the language. Turning the switch off replaces Home's mic with the wide "Add expense" button.
  - Apple Intelligence off or downloading: "Not ready yet", with a line saying where to turn it on. The switch stays.
  - Voice can't work on this phone: "Not available", no switch, and a line saying what voice needs.
- **Categories:** Manage Categories, with how many there are, opens the Categories screen.
- **Repeating:** Repeating Expenses, with how many there are, opens the Repeating list, soonest first. Each row shows how often it repeats, its next date and its next amount. When only the next one's amount was changed, the usual one shows under it: "Usually $45.00".
  - Tapping a row opens the next expense, to change or delete it.
  - Swiping a row and tapping Stop asks first. Nothing more is added, and expenses already saved stay.
  - One that has ended leaves the list once its last day has passed. With none, the list says how to repeat an expense.
- **Currency:** automatic from the region, as plain text.
- **Data:** Delete All Data, in red. It asks first: "Delete all data?", with Cancel and Delete All.
- **About:** the version, and a Privacy page in the app.
- **Later:** reminders, iCloud sync and export.

## Developer mode (debug builds only)

Behind `#if DEBUG`, reached from the bottom of Settings:

- Build and device info, with live Apple Intelligence availability.
- Feature flags: voice input, use the on-device model (off uses a rule-based mock parser), chart switcher, iCloud sync, duplicate warning, multiple expenses per sentence.
- Device simulation: real, no Apple Intelligence, model downloading, or iOS 17.
- Buttons that trigger each error state.
- Model playground: parse a typed sentence and show the JSON and how long it took.
- Overrides for today's date and the currency.
- Data tools: seed sample data, wipe data, export the store, reset onboarding.
- Notification tools: send a test, view pending, clear all.

## Empty states

First launch shows $0.00 tiles, an empty chart that says spending will show up here, and an example phrase to try. Search with no results shows the standard iOS "No Results" view.

## Technical notes

- SwiftUI, SwiftData, Swift Charts.
- `SpeechAnalyzer` (iOS 26) for on-device transcription.
- Foundation Models with guided generation (a `@Generable` expense struct). Give the model today's date, the time zone and the category list in its instructions.
- Ask for microphone permission only the first time the user taps the mic.

## Out of scope for v1

Paywall (the app is free), budgets, income and refunds, languages other than English, maps.
