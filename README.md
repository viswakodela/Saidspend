<img src="docs/images/app-icon.png" alt="Saidspend app icon" width="96">

# Saidspend

An iPhone and iPad app for tracking what you spend. Say "Spent forty-two fifty on dinner at Sakura Sushi on Tuesday", check what it understood, and save.

Most people stop tracking expenses because typing each one in is a chore. Saying it takes a few seconds. You can always type one instead.

## 🔒 It never leaves your device

**Your voice and your expenses stay on your device.**

- No server
- No account
- No analytics

## 🧠 Powered by Apple's on-device model

**The AI runs on your device, not in the cloud.** It's the model behind Apple Intelligence.

1. Apple's speech recognition turns your voice into text, on the device.
2. The on-device model picks out the amount, what, where, date and category.
3. You check it and tap Save.

## Screenshots

| Say it | Check it | See it |
| --- | --- | --- |
| <img src="docs/images/listening.png" alt="Listening sheet showing the words as they are heard" width="250"> | <img src="docs/images/confirm.png" alt="Confirm card with amount, what, where, category and date filled in" width="250"> | <img src="docs/images/home.png" alt="Home with totals, a spending chart and recent expenses" width="250"> |

| Type it | Look back | Dark mode |
| --- | --- | --- |
| <img src="docs/images/manual-entry.png" alt="New Expense form" width="250"> | <img src="docs/images/all-expenses.png" alt="All expenses for December, grouped by day" width="250"> | <img src="docs/images/home-dark.png" alt="Home in dark mode with the category chart" width="250"> |

_Simulator screenshots with sample data. For the voice ones, the sentence was fed in as text instead of through the mic._

## What works today

- **Voice:** say one expense or several at once. The app fills in the amount, what, where, category and date. Nothing is saved until you tap Save.
- **Typing:** a short form for any expense.
- **Repeating expenses:** set an expense such as rent to repeat, from weekly to yearly, on the typed form. You can change or stop it later.
- **Categories:** see what you spent in each this month, and add your own with a name and a symbol.
- **Home:** totals for today, this week and this month, three charts, upcoming expenses and recent ones.
- **All expenses:** browse by month, search, filter by category, and delete with Undo.
- **Expense details:** tap an expense to see it, change it or delete it.
- **Settings:** turn voice off, and see your currency and the privacy page.

## Planned

- Renaming and deleting your own categories
- Reminders and a first-launch guide
- iCloud sync and CSV export

## What you need

- **To use the app:** iOS 17.6 or later.
- **To use voice:** iOS 26 or later, a device with Apple Intelligence turned on, and English as its first language. On devices that can't run it, the mic is hidden and typing still works.

## Run it

1. Open `Saidspend.xcworkspace` in Xcode 27, not the `.xcodeproj`.
2. Run the **Saidspend** scheme on a simulator.
3. To fill it with sample expenses, add `-sampleData` to the scheme's launch arguments. This skips onboarding.
4. To see onboarding again, add `-onboarding`. Put `available`, `notReady` or `unavailable` after it to pretend that's what voice can do.

Press ⌘U to run all the tests.

## How it's built

Swift 6, SwiftUI, SwiftData, Swift Charts, Speech and Foundation Models. No third-party packages.

- [Product spec](docs/PRODUCT.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Design system](docs/DESIGN_SYSTEM.md)
- [Voice decisions](docs/VOICE.md)
- [Other decisions](docs/DECISIONS.md)
