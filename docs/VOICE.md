# Saidspend — voice flow decisions

What was decided for adding expenses by voice, and why. The flow itself is in [PRODUCT.md › Voice flow](PRODUCT.md#voice-flow); other decisions are in [DECISIONS.md](DECISIONS.md); voice questions still open are in [OPEN_QUESTIONS.md › Voice](OPEN_QUESTIONS.md#voice).

Add an entry whenever direction changes. Don't rewrite old ones; mark them superseded. Newest at the top of each section.

## Foundations

How the voice flow is built. These are expensive to change once it exists.

| Date | Decision | Why |
| --- | --- | --- |
| 2026-12-23 | **The mic and the model sit behind two small protocols**, `SpeechListening` and `ExpenseParsing`, taken from the working `SpeechListener` and `ExpenseParser`. Every time limit waits on an injected clock. | The follow-up planned on 2026-12-13. Tests send the words, the interruptions and the answers themselves, and move time by hand. |
| 2026-12-13 | **Voice is built on `SpeechAnalyzer` and Foundation Models directly first.** Protocols and fakes are pulled out of the working code afterwards, shaped by what the real APIs give. Replaces the protocols-first decision below. | The protocols were designed before using either API, and were hard to follow or judge. |
| 2026-12-06 | **The model picks out the raw words; Swift code works out the values.** For each expense the model returns the phrases as spoken (amount `"forty-two fifty"` or `"$42.50"`, date `"on Tuesday"`, category `"dinner"`). Our code turns them into a `Decimal`, a `Date` and one of the user's categories. | The small on-device model is good at finding words but unreliable with dates and arithmetic, and the user's categories change. Our code can be tested and fixed. The date phrase also gives the confirm card's "Date from 'on Tuesday'" line. |
| 2026-12-06 | **Voice is one sheet that changes step**: Listening, Understanding, then Confirm or "Didn't catch that". It grows taller for Confirm instead of closing and opening a second sheet. | No gap or re-slide between steps. Chaining sheets in SwiftUI is fiddly and prone to timing bugs. |
| 2026-12-06 | **Voice always works with a list of expenses.** The parser returns a list, and the confirm step holds a list of drafts; one expense is a list of one. | Saying several expenses at once is wanted. Going from one to many later would mean reworking the parser, view model, confirm step and tests. |
| 2026-12-06 | *Superseded 2026-12-13, see above.* **Speech-to-text and the expense parser sit behind small protocols, each with a fake.** Only the real implementations use `SpeechAnalyzer` and Foundation Models, inside `@available(iOS 26, *)`. The rule-based mock parser from Developer mode is one of the fakes. | The voice flow builds, previews and tests on any simulator and on iOS 17.6, and the availability checks stay in two places. |

## Availability and permissions

| Date | Decision | Why |
| --- | --- | --- |
| 2026-12-29 | **Voice asks only for the microphone**, not for speech recognition. | Apple's speech permission applies only to `SFSpeechRecognizer`, and the app uses `SpeechAnalyzer`. |
| 2026-12-23 | **Voice is on in every build.** The mic shows normally when the model is ready, dimmed to 50% while Apple Intelligence is off or downloading, and not at all on phones that can't run the model. Home updates by itself when that changes. | The voice flow is built. Ends the "forced off" decisions in [DECISIONS.md](DECISIONS.md). |
| 2026-12-23 | **The mic shows only when English is the phone's first language.** Narrows the 2026-12-06 decision on languages below. | Apple's model supports more languages, but spoken dates and amounts are only read in English until [#63](https://github.com/viswakodela/Saidspend/issues/63). |
| 2026-12-23 | **A missing speech model shows "Voice is getting ready" at once** and downloads in the background, also after the sheet closes. | The sheet used to say "Listening" during the download, while nothing was listening. |
| 2026-12-06 | **The speech language pack not being on the phone yet** (first use, or offline) shows the "Voice is getting ready" screen. | On-device speech needs its own download, separate from Apple Intelligence. One "not ready" screen covers both. |
| 2026-12-06 | **Microphone blocked by parental controls or device management** shows the "Microphone is off" screen without Open Settings. First-time permission prompts appear over the Listening sheet. | Open Settings can't fix a restriction, so the button would be a dead end. |
| 2026-12-06 | **A phone or Apple Intelligence language the model doesn't support** hides the mic, the same as the model being unavailable. | English only in v1. Manual entry still works. |
| 2026-12-06 | **Settles open question 20:** with Apple Intelligence off or downloading, Home shows the mic at reduced opacity, and tapping it opens "Voice is getting ready". | Tells people voice exists and why it isn't ready, instead of hiding it. |

## Listening

| Date | Decision | Why |
| --- | --- | --- |
| 2026-12-23 | **The waveform shows how loud the mic is, but loudness never keeps listening going.** Each chunk of sound adds a bar, about 12 a second. Only new words restart the 5 seconds of silence. | A noisy room would otherwise keep the mic on until the 60 second limit. |
| 2026-12-23 | **Leaving the app while listening** keeps the words like a call does. Understanding starts when the user comes back, with its full 10 seconds. | iOS pauses the app in the background, which would use up the 10 seconds and always open Confirm with the raw transcript. |
| 2026-12-23 | **The 5 and 60 seconds count from when the mic is on**, not from when the sheet opens. The 5 seconds start over with each new word; the model settling words it already sent doesn't count. | The permission prompt would use up the time before the user can speak. |
| 2026-12-06 | **Silence:** about 5 seconds with no words at all shows "Didn't catch that". About 5 seconds of silence after some words stops listening and goes to the confirm card. | People pause after they finish speaking. That pause means "done", not "failed". |
| 2026-12-06 | **Tapping Stop before any words** shows "Didn't catch that". | There's nothing to put on a confirm card. |
| 2026-12-06 | **Listening stops by itself after about 60 seconds** and goes to the confirm card. | A long ramble would overflow the on-device model's context window, and real expenses take a few seconds to say. |
| 2026-12-06 | **"Type instead" while listening drops the transcript** and opens a blank Manual entry. | Manual entry has no "you said" area, and a half-spoken sentence rarely maps cleanly onto the form. |
| 2026-12-06 | **Swiping the Listening sheet down always cancels without asking**, even after words were heard. | The spec makes swipe-down the cancel gesture, and nothing has been saved yet. |
| 2026-12-06 | **Audio interruptions other than calls** (Siri, an alarm, another app taking the mic, headphones connecting or disconnecting) are treated like a call: keep the transcript and go to the confirm card. | One rule for every interruption, and the user never loses what they said. |
| 2026-12-06 | **A second tap on the mic while a session is starting is ignored** by the view model. | Prevents two listening sessions at once. |

## Understanding what was said

| Date | Decision | Why |
| --- | --- | --- |
| 2026-12-23 | **An amount said in another currency isn't converted.** It's saved in the user's currency, and the words go into Notes: "Said as thirty euros". "Dollars" or "pesos" counts as the user's own when their currency has that name. | Converting needs exchange rates, and the app works offline. The note shows what was really said. |
| 2026-12-22 | **A place that only fills the field is dropped:** "N/A", the date again, or the What again ("Brunch"), unless it was said as a place ("Flight to Chicago"). Other places nobody said are still accepted, as decided on 2026-12-06. | On the real model, 9 of 48 test sentences came back with a made-up place like these. |
| 2026-12-22 | **With no What and no place, the category is Other**, unless the category itself was said. | There's nothing to judge it from. The model answered Food & Dining for "Spent $75 yesterday". |
| 2026-12-22 | **Named days such as "Black Friday" or "Cyber Monday"** can't be read, so the card asks for a date. | Reading only the weekday would silently save the wrong day. |
| 2026-12-06 | **Spoken amounts are checked against a fixed set of test sentences** ("forty-two fifty", "twenty bucks", "1.5k", no amount) before voice turns on. | "Forty-two fifty" could be $42.50 or $4,250. The set makes the model's behaviour visible and repeatable. |
| 2026-12-06 | **Refunds or income said aloud** open the confirm card with the amount empty. | Expenses only in v1. An empty amount makes the user decide, and the app never speaks back. |
| 2026-12-06 | **A spoken category that doesn't exist** (or one the model makes up) becomes Other, and the spoken word goes into Notes. | Never creates categories by accident, and the word isn't lost. |
| 2026-12-13 | **The model picks the category from the user's list.** Changes the 2026-12-06 "Swift works out the values" rule for categories only. Each request lists the user's category names; the model answers with the best fit, judged from what was bought or else the place ("Home Depot" → Shopping), or the spoken word when none fits. Swift matches the answer to a category by name, ignoring case. | A word list can't cover every way of saying it, and can't guess from a place. Custom categories work without changes. Swift still checks the answer, so the model can never create or invent a category. |
| 2026-12-06 | **Dates without a year, or a weekday that is today** ("December 30" said in January, "last Tuesday" on a Tuesday) resolve to the most recent past date. | Expenses are almost always logged after they happen. Matches "last Friday means the most recent Friday". |
| 2026-12-13 | **A date that can't be read** ("November 31", "sometime", "next Friday") leaves the date empty, like a missing amount. The Date row reads *Date (needed)* with a *Choose* button, a red error line under the fields says *We couldn't read "November 31" as a date. Choose one to save.*, and Save stays off until a date is picked. *Choose* opens a calendar with *Done*, so today can be picked too. A missing amount or What gets the same red line. | Never guesses: today is never saved by accident, and the user sees which words failed. Matches the empty-amount pattern. |
| 2026-12-13 | **An amount or What the model made up is dropped.** The amount is kept only if its words were said and aren't part of the date ("30" in "November 30"); What only if every one of its words was said and it isn't just the amount or date ("200 dollars"). When What is dropped or not said, the place fills it ("Home Depot"); with no place either, What stays empty and shows the red error. | The on-device model sometimes fills fields nobody said ("$42.50", "Money"). The place is the user's own words and is what the expense list already falls back to. Guessing a category from the place belongs in Category, not What. |
| 2026-12-06 | **Details the model fills in that nobody said** (such as a place) are accepted. The confirm card is where the user catches them. | The confirm card always shows before saving, which already covers model mistakes. |
| 2026-12-06 | **"Understanding…" can be cancelled by swiping down.** After about 10 seconds the app stops waiting and opens the confirm card with the transcript in What. Settles open question 21: the Listening sheet shows "Understanding…" while the model works. | Never a dead end, matching the model-failure rule. |

## Confirm and saving

| Date | Decision | Why |
| --- | --- | --- |
| 2026-12-23 | **Several expenses said at once each get a card in one scrolling sheet** (settles open question 25). Each card says "Expense 1 of 2" and has a trash button; one button saves them all, and waits until every card is complete. With one card left it looks like the usual card. The design is on the canvas: `ConfirmTwo`. | Everything is checked in one place with one save, and a wrong card can be dropped without saying it all again. |
| 2026-12-23 | *Superseded by the row above.* **Until Confirm shows a card for each expense, only the first one heard is kept.** The others are dropped, not saved. | Save must never store an expense the user didn't check. Several cards come with [#32](https://github.com/viswakodela/Saidspend/issues/32). |
| 2026-12-06 | **The confirm card has a small mic button to say it again.** | Re-recording is faster than fixing every field by hand. |
| 2026-12-06 | **Swiping the confirm card down after an edit asks "Discard this expense?"**, the same as Manual entry. | One rule for every expense sheet. |
| 2026-12-06 | **A confirm card lost because the app was closed in the background isn't restored** in v1. | Rare, and restoring it means storing unsaved drafts. |
| 2026-12-06 | **"Today" is when the user started speaking**, so a sentence begun at 11:59 PM keeps that day even if the card shows after midnight. | The user means the day they were speaking in. |
