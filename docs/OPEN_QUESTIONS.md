# Saidspend: open questions

Gaps found by checking every screen on the [design canvas](https://claude.ai/artifact/Eui8kysapj6oq6eT3TfQk7) against [PRODUCT.md](PRODUCT.md) on 2026-11-29. Each has a suggested answer. Settle the questions for a screen when you start building it, then move the answer to [DECISIONS.md](DECISIONS.md) and delete it here.

Numbers match the original review, so gaps in the numbering are questions already settled (1: categories use an SF Symbol with rank colours; 2: expenses store a date only).

## Foundational

| # | Question | Suggestion | Decide when |
| --- | --- | --- | --- |
| 3 | **Looking at past months.** Every screen is fixed on the current month, and nothing opens October's list or totals. | All expenses gets a month picker in its title. Home always shows the current month. | Building All expenses |
| 4 | **Onboarding contradicts iCloud sync.** Screen 2 says "No account and no cloud… your expenses never leave it", but Settings has iCloud Sync. | Reword to "No account, no servers. Synced only through your own iCloud, if you turn it on." | Building onboarding, or turning on iCloud |
| 5 | **iPhone only?** DECISIONS.md says iPhone only, but the project builds for iPhone and iPad (`TARGETED_DEVICE_FAMILY = 1,2`). | Switch to iPhone only. It's a build setting, so it needs Viswa's OK. | Any time |

## Settings

| # | Question | Suggestion |
| --- | --- | --- |
| 6 | Daily reminder and weekly summary show a time and day, but nothing changes them. | Tapping the row opens a time picker (plus a day picker for weekly). |
| 7 | Language has a chevron, but English is the only language in v1. | Show "English" as a plain value, with no chevron. |
| 8 | Currency "Automatic (CAD)" has a chevron that leads nowhere. Can people override it? | Read-only for v1. |
| 9 | Export as CSV: everything, or a date range first? | Everything, straight to the share sheet. |
| 10 | Delete All Data has no confirmation, and it can't be undone. | A standard destructive confirmation dialog. |
| 11 | Privacy: an in-app page or a website? | A short in-app page. |
| 28 | Notifications denied: the reminder toggles don't explain anything. | A footer saying notifications are off, with an Open Settings link. |

## Categories

| # | Question | Suggestion |
| --- | --- | --- |
| 12 | New Category… (on Categories and in Manual entry's category menu) has no create screen. | A small sheet with a name field and a grid of SF Symbols to pick from. |
| 13 | Rename (custom categories only) isn't designed. | The same sheet, pre-filled. |
| 14 | Tapping a category row does nothing. | Open All expenses filtered to that category. |
| 34 | Where do category symbols show? The designs have a grey dot on Categories and merchant initials ("CC") on expense rows. | Show the symbol in the category picker, on the Categories list (replacing the grey dot) and in the donut legend. Try symbol vs initials for expense rows on the canvas. |

## All expenses

| # | Question | Suggestion |
| --- | --- | --- |
| 15 | The category filter button has no picker designed. | A native menu of categories with checkmarks. |
| 16 | Search with no results isn't designed. | The standard iOS "No Results" view. |
| 22 | The Undo toast for deletes isn't designed. | A small glass toast at the bottom ("Expense deleted · Undo") for about 5 seconds. |

## Confirm card, Manual entry, Edit

| # | Question | Suggestion |
| --- | --- | --- |
| 17 | The spec wants Today / Yesterday / pick a date on Manual entry. Manual entry now has a native category menu and compact date picker, but no Today / Yesterday chips. | Add Today and Yesterday chips beside the date picker. |
| 34 | Save is disabled until amount and What are filled in, but nothing points at the empty field apart from What's "Required" placeholder. | Leave it; or tint the empty field's label when the disabled Save is tapped. |
| 35 | With the keyboard up, the sheet moves up and "New Expense" slides under the drag indicator. The first swipe down then closes the keyboard instead of asking to discard. | Give the heading more top space, and dismiss the keyboard on scroll. |
| 36 | The sheet background (`elevatedBackground`) is turned off, so in dark mode the fields card (`#1C1C1E`) blends into the system sheet. | Turn `presentationBackground(.elevatedBackground)` back on. |
| 23 | Feedback after Save expense? | Close the sheet with a light haptic. The new row in "Today" is the confirmation. |
| 24 | Duplicate, future-date and foreign-currency warnings aren't designed. | One small warning line on the card, styled like "Date from 'on Tuesday'". |
| 25 | Two expenses in one sentence ▸ two confirm cards isn't designed. | Leave it out of v1 and keep the flag off. |
| 26 | "Save failed" (in Dev mode's error list) has no screen. | An alert that keeps the data on the card. |
| 29 | Expense detail for a typed expense: the voice quote has nothing to replace it. | "ADDED · NOV 28" with no quote. |

## Voice

| # | Question | Suggestion |
| --- | --- | --- |
| 20 | Home with the mic greyed out (Apple Intelligence off or downloading) isn't designed. | The same mic button at reduced opacity. Tapping it opens "Voice is getting ready". |
| 21 | Nothing shows while the model works between Done and the Confirm card. | A short "Understanding…" state on the Listening sheet. |

## Home

| # | Question | Suggestion |
| --- | --- | --- |
| 30 | Three Home layouts exist: the chart switcher, "Where it went" donut, and "Spent so far" trend. Which is real? Do the extras ("−8% vs Oct", "$65.80 / day avg", "Top categories · See all") belong on it? | The chart switcher Home is the real one. The other two are references only. |
| 31 | Do the tiles, bars and donut slices do anything when tapped? | A bar shows that day's total, and a slice opens All expenses filtered to that category. The tiles don't do anything. |
| 37 | The "Tap to say an expense" bar uses 13 pt Archivo Expanded in uppercase, which matches no text style. It uses `subheadline` for now. | Add a brand style for it to MobileDesignSystem, or settle on an existing one. |

## Onboarding

| # | Question | Suggestion |
| --- | --- | --- |
| 27 | Screen 1 for devices without voice isn't designed. | Same layout, with a typed example. |

## Outside the screens

| # | Question | Suggestion |
| --- | --- | --- |
| 19 | Edit can be opened from Home or All expenses; Back should return to where you came from. | Implementation detail, nothing to decide. |
| 32 | What does tapping a notification open? | The daily reminder opens Home with the Listening sheet up (Manual entry without voice). The weekly and month-end ones open Home. |
| 33 | No app icon or launch screen design. | Design them on the canvas. |
