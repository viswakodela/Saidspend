# Saidspend — design system

Sources, copied 2026-11-28:

- [Design canvas](https://claude.ai/artifact/Eui8kysapj6oq6eT3TfQk7): every screen in light and dark, plus the Typography and Colour palette boards. Ocean, Sorbet, Rosé and Mist gradient options are kept there for later.
- [Inspect page](https://claude.ai/artifact/EZYgDWMTQF9244x2Rps97X): click any element to see its size, spacing, corner radius, colour tokens, text style and a SwiftUI snippet. Use it when building a screen.

If this file and the canvas disagree, the canvas wins. Then update this file.

**In code** everything here lives in the local Swift package `Packages/MobileDesignSystem/`: `AppTextStyle` with `.textStyle()` / `.textDesign()`, the colour tokens (`ColorToken`, exposed as `Color.name` and `.name`), the two gradients and the bundled fonts. Change values there and here together. See the package README for usage.

## Principles

- **Minimal, not bold.** The brand gradient is used sparingly.
- **Native first.** Use Apple's iOS 26 components wherever one exists: Liquid Glass circular back, close and toolbar buttons; system switches; segmented controls; inset grouped lists; pickers; the compact date picker; the search bar. Large titles sit below the toolbar buttons, as in iOS. Bottom sheets open over a see-through dimmed scrim.
- **Brand styling only for brand content:** headings, amounts, charts and the "Tap to say an expense" mic button.
- **Light and dark mode always.** Every token has both values.
- **Look:** warm paper background, bold wide uppercase headings, small monospaced labels, and a dark chart card in both modes. Home has a soft lavender wash at the top.

## Typography

Twelve styles named after Apple's, at Apple's default sizes (Dynamic Type "Large"). Each scales with Dynamic Type from the matching system style.

| Style | Design | Font | Size / line height | Tracking | Case | Used for |
| --- | --- | --- | --- | --- | --- | --- |
| `extraLargeTitle` | brand | Archivo Expanded ExtraBold | 52 / 52 | −1.0 | — | Big amounts on Confirm, Edit, Manual entry |
| `largeTitle` | brand | Archivo Expanded ExtraBold | 34 / 41 | −0.4 | UPPER | Screen titles like NOVEMBER on Home, onboarding headings |
| `title1` | brand | Archivo Expanded ExtraBold | 28 / 34 | −0.3 | — | What was said and "Didn’t catch that" on the voice sheet |
| `title2` | brand | Archivo Expanded ExtraBold | 22 / 28 | −0.2 | UPPER | Expense name on Edit, donut total |
| `title3` | brand | Archivo Expanded Bold | 20 / 25 | 0 | — | "You said" quote, "Try saying" hint |
| `headline` | system | SF Pro Semibold | 17 / 22 | 0 | — | Nav titles, buttons, sheet headings |
| `body` | system | SF Pro Regular | 17 / 22 | 0 | — | List rows, form fields, settings |
| `callout` | system | SF Pro Regular | 16 / 21 | 0 | — | Empty-state and explainer text |
| `subheadline` | system | SF Pro Semibold | 15 / 20 | 0 | — | Expense row names |
| `footnote` | system | SF Pro Regular | 13 / 18 | 0 | — | Helper text under lists, section headers |
| `caption1` | system | SF Pro Regular | 12 / 16 | 0 | — | Secondary details, timestamps |
| `caption2` | mono | JetBrains Mono SemiBold | 11 / 13 | +0.8 | UPPER | Small labels, chart axes, tags |

Notes:

- `extraLargeTitle` borrows Apple's visionOS name and scales relative to `.largeTitle`. In SwiftUI, `title1` maps to `.title` and `caption1` to `.caption` for `relativeTo:`.
- At large accessibility sizes, wide uppercase headings switch to normal width and a smaller size.
- For aligned amounts in lists, use SF with `.monospacedDigit()`, not mono.

### API

Viswa's pattern from another project, reused here:

```swift
Text("November").textStyle(.largeTitle())
Text("Coffee & croissant").textStyle(.subheadline())
Text("Today").textStyle(.subheadline()).textDesign(.brand)   // swap family for one view
VStack { … }.textDesign(.mono)                                 // or for a whole container
```

- `AppTextStyle` is an enum with one case per style above. `.textStyle(_:)` applies size, weight, line spacing, tracking and case.
- Custom fonts use `Font.custom(_:size:relativeTo:)` so they scale with Dynamic Type.
- `.textDesign(.brand | .mono | .system)` is an environment modifier, like Apple's `.fontDesign`. Mono turns on uppercase automatically.
- Style names must follow Apple's naming. Never invent names like `displayHero`.

### Fonts

Both are under the Open Font License and are bundled with the app.

Done: the static files `ArchivoExpanded-ExtraBold.ttf`, `ArchivoExpanded-Bold.ttf` and `JetBrainsMono-SemiBold.ttf` (from the Archivo and JetBrains Mono GitHub repos) are bundled in `Packages/MobileDesignSystem/Sources/MobileDesignSystem/Resources/Fonts/` with their licences. The package registers them with Core Text through `DesignSystem.registerFonts()`, because packages can't use `UIAppFonts`. PostScript names match the file names.

## Colour

42 tokens: 40 solid colours plus 2 gradients. In code they are dynamic colours defined in `MobileDesignSystem` (not an asset catalog), each with a light and a dark value, used as `Color.secondaryLabel` or `.foregroundStyle(.secondaryLabel)`. Names follow Apple's semantic colours. Secondary text uses one warm grey (#5E5A53 / #A39E94), and dark cards and grouped lists use #1C1C1E.

The app tint is `AccentColor` in the app's asset catalog, with the same values as `tintColor` (a test checks this). Don't put `.tint(.tintColor)` on the whole app or a whole screen: alerts take it for their buttons, and it's too pale to read there. Without it, alert buttons use the label colour and destructive ones stay red. A spinner needs its own `.tint(.tintColor)`.

Naming exceptions in code: the solid accent is `tintColor` (SwiftUI's `accentColor` name is taken), and `separator` is written `Color.separator` because SwiftUI already has a `.separator` shape style.

### Brand (Dusk)

| Token | Light | Dark | Use |
| --- | --- | --- | --- |
| `accentGradient` | #CBB9F2 → #EDB8D3 → #F7CFB5 (135°) | #A897EE → #E59CC1 → #F2B994 | Mic button, today's bar, Month tile, category tags, onboarding cards |
| `accentColor` (code: `tintColor`) | #D6A0CC | #E09CC6 | Chart line and dots, category swatches, focus ring. Also the app tint, through `AccentColor` in the app's asset catalog |
| `onAccent` | #141312 | #141312 | Text and icons on the accent |
| `accentHalo` | #D6A0CC · 20% | #E09CC6 · 18% | Glow around the listening mic |
| `backgroundWash` | #ECE6F4 → #F3EFE7 (top to bottom) | #1C1824 → #0F0E0D | Lavender fade at the top of Home |

In code: `.fill(.accentGradient)`, `.background(.backgroundWash)`, and `Gradient.accentGradient` for Swift Charts.

### Backgrounds

| Token | Light | Dark | Use |
| --- | --- | --- | --- |
| `systemBackground` | #F3EFE7 | #0F0E0D | Every screen |
| `secondarySystemBackground` | #FFFFFF | #1C1C1E | Cards, stat tiles, donut card |
| `tertiarySystemBackground` | #E9E4DA | #2A2825 | Avatars, chips, empty bars |
| `secondarySystemGroupedBackground` | #FFFFFF | #1C1C1E | Inset grouped lists: Settings, forms, Categories |
| `elevatedBackground` | #F3EFE7 | #151412 | Sheets: Confirm, Listening, Didn't catch that |
| `inverseBackground` | #141312 | #1C1C1E | Home chart card (dark in both modes) |

### Text

| Token | Light | Dark | Use |
| --- | --- | --- | --- |
| `label` | #141312 | #F3EFE7 | Titles, amounts, body text |
| `secondaryLabel` | #5E5A53 | #A39E94 | Dates, merchants, list values and footers, mono labels |
| `tertiaryLabel` | #A39E94 | #6E6A62 | Hints, placeholders, faint text |
| `quaternaryLabel` | #C4C4C7 | #5A5A5E | Disclosure chevrons |

### Separators

| Token | Light | Dark | Use |
| --- | --- | --- | --- |
| `separator` | #3C3C43 · 18% | #545458 · 50% | Row dividers in grouped lists |
| `opaqueSeparator` | #DAD4C8 | #2E2C28 | Card borders, Home row dividers, dashed boxes |

### Fills and controls

| Token | Light | Dark | Use |
| --- | --- | --- | --- |
| `primaryButton` | #141312 | #F3EFE7 | Save buttons, "Tap to say an expense" bar |
| `onPrimaryButton` | #F3EFE7 | #141312 | Text on the primary button |
| `tertiarySystemFill` | #767680 · 12% | #767680 · 24% | Date pill, segmented-control track |
| `segmentSelected` | #FFFFFF | #636366 | Selected segment |
| `systemGreen` | #34C759 | #30D158 | Switch on track |
| `switchTrackOff` | #E9E9EA | #39393D | Switch off track |
| `disabledFill` | #D9D3C7 | #2E2C28 | Save button before the amount is filled in |
| `disabledLabel` | #5E5A53 | #8A857C | Text on a disabled button |

Native controls (Toggle, segmented Picker) draw their own colours. These tokens exist so mockups match; don't restyle system controls to use them.

### Status and materials

| Token | Light | Dark | Use |
| --- | --- | --- | --- |
| `systemRed` | #D70015 | #FF453A | Delete, errors, destructive actions |
| `success` | #248A3D | #30D158 | Healthy states in Developer mode |
| `glassFill` | #FFFFFF · 62% | #3A3834 · 55% | Glass buttons (approximation for mockups) |
| `glassBorder` | #FFFFFF · 85% | #FFFFFF · 14% | Edge highlight on glass buttons (approximation) |
| `scrim` | #141312 · 45% | #000000 · 62% | Behind every bottom sheet |
| `grabber` | #3C3C43 · 30% | #EBEBF5 · 30% | Sheet handle |

In code, use the real `.glassEffect()` / `.buttonStyle(.glass)` on iOS 26 rather than `glassFill`/`glassBorder`. On iOS 17–25, fall back to `.ultraThinMaterial`.

### Charts

The chart card is dark in both modes, so most of these are the same in light and dark.

| Token | Light | Dark | Use |
| --- | --- | --- | --- |
| `chartLabel` | #F3EFE7 | #F3EFE7 | Text on the chart card |
| `chartSecondaryLabel` | #A7A196 | #A39E94 | Axis labels and totals |
| `chartChip` | #2A2825 | #2A2825 | Chips and empty bars on the chart card |
| `chartBar` | #E9E4DA | #CFC9BE | Past days' bars |
| `chart1` | #D6A0CC | #E09CC6 | Biggest category (accent) |
| `chart2` | #F3EFE7 | #F3EFE7 | Second category |
| `chart3` | #C9C2B5 | #C9C2B5 | Third category |
| `chart4` | #8F897F | #8F897F | Fourth category |
| `chart5` | #615C55 | #615C55 | Fifth category |
| `chart6` | #3D3A36 | #3D3A36 | Sixth category and Other |
| `waveformInactive` | #D3CDC1 | #3A3733 | Unspoken part of the listening waveform |

In code, `Color.chartPalette` lists `chart1`…`chart6` in rank order, for colouring slices by position.

## Components

Reusable views in `Packages/MobileDesignSystem/Sources/MobileDesignSystem/Components/`. They take plain strings and SF Symbol names, never app types, and are named for how they look, not where they're used (`AccentIconButton`, not `AddExpenseButton`). A component made of one file sits directly in `Components/`; one with several files (`InputField/`, `BottomSheet/`, `GlassMessage/`) gets its own folder. App-specific wrappers (like `ExpenseRowView`, which maps an `Expense` onto `RowItem`, or `VoiceEntryBarView`) live in `Saidspend/DesignSystem/`.

| Component | What it is | Tokens |
| --- | --- | --- |
| `CardBase(style:cornerRadius:)` | Just the rounded background: fill, border, corner radius. Content and padding are the caller's. `.standard` white card with border, `.accent` gradient, `.inverse` dark in both modes (content drawn in the dark scheme) | `secondarySystemBackground` + `opaqueSeparator`, `accentGradient`, `inverseBackground` |
| `SummaryTile(title:value:style:)` | Mono label over a brand amount, radius 14. `.standard` or `.accent` | `caption2`, `subheadline` brand, `secondaryLabel`, `onAccent` |
| `IconTile(systemName:style:)` | SF Symbol on a rounded square. `.standard` 38 pt, radius 11, for a row. `.large` 56 pt, radius 16, on the label colour, for the heading of a detail screen | `tertiarySystemBackground`, `title2`, `label`, `systemBackground` |
| `RowItem(style:)` | List row with a bottom divider. `.standard(systemName:title:titleSymbol:subtitle:value:valueColor:)`: icon tile, uppercase title with an optional small symbol after it (the repeat mark), mono subtitle, brand trailing value (grey for an upcoming expense). `.grouped(…)`: the same parts in plain iOS text with no divider, for white cards in a grouped list. `.groupedDetails(systemName:title:details:value:valueDetail:)`: like `.grouped`, with several lines under the title and an optional one under the value, which moves below them at accessibility text sizes. More styles get added as cases | `subheadline`, `caption2`, `footnote`, `opaqueSeparator` |
| `SectionHeader(title:detail:)` | Brand uppercase heading, optional mono detail on the right | `footnote` brand, `caption2`, `secondaryLabel` |
| `SubsectionHeader(title:detail:)` | Small mono heading for a group inside a section, with a detail on the right, such as a day and its total | `caption2`, `secondaryLabel` |
| `GroupedSectionHeader(title:detail:)` | Plain iOS heading above a card in a grouped list, with a detail on the right | `footnote`, `secondaryLabel` |
| `EmptyMessageCard(title:message:)` | Dashed card with a brand title and a line under it, for an empty list | `subheadline` brand, `callout`, `secondaryLabel`, `tertiaryLabel` |
| `DisclosureButton(_:action:)` | Centred text button with a small chevron right after the text, at least 44 pt tall, for opening another screen ("See all expenses") | `subheadline`, `label` |
| `AccentTag(_:isCapsule:)` | Mono text on the gradient, radius 6. `isCapsule` rounds the ends fully, for a tag on its own such as a category | `caption2`, `onAccent`, `accentGradient` |
| `LegendItem(color:title:value:)` | One chart legend row on the dark card: 9 pt swatch, name, mono value on the right | `caption1`, `caption2`, `chartLabel`, `chartSecondaryLabel` |
| `ChartAxisLabels(leading:center:trailing:)` | The mono labels under a chart on the dark card, such as NOV 1 · DAILY SPEND · NOV 30 | `caption2`, `chartSecondaryLabel` |
| `PrimaryButton(_:systemName:action:)` | Full-width 52 pt capsule, optional symbol before the title, 40% when disabled. "Add expense" on Home, "Save expense" | `headline`, `primaryButton`, `onPrimaryButton` |
| `FieldError(_:)` | Red footnote line with an `exclamationmark.circle`, for a field that still needs a value. "We didn’t hear an amount. Type it in to save." on the voice confirm card | `footnote`, `systemRed` |
| `GlassIconButton(systemName:accessibilityLabel:size:action:)` | Round Liquid Glass button (`glassEffect`) on iOS 26, glass tokens before. The "+" beside the voice bar | `title3`, `glassFill`, `glassBorder` |
| `GlassButton(_:size:fillsWidth:action:)` | Liquid Glass capsule with a short title (`glassEffect`) on iOS 26, glass tokens before. `.regular` 44 pt ("Type instead") or `.large` 52 pt beside a `PrimaryButton` ("Discard"). `fillsWidth` stretches it across its container ("Type it instead" on the voice error step) | `subheadline`, `headline`, `glassFill`, `glassBorder` |
| `GlassMessage(_:actionTitle:action:)` / `.glassMessage(item:message:actionTitle:offset:action:)` | Glass bar at the bottom with a checkmark, a short message and one button ("Expense deleted" · Undo). The modifier shows it while `item` has a value and hides it after 5 seconds, or keeps it up with VoiceOver on. `offset` moves it down along with a screen's bottom buttons | `subheadline`, `tintColor`, `onAccent`, `tertiarySystemFill`, `glassBorder` |
| `AccentIconButton(systemName:accessibilityLabel:size:action:)` | Round button with a symbol on the gradient, default 60 pt. The stop button on the voice sheet | `title2`, `onAccent`, `accentGradient`, `accentHalo` |
| `Pill(_:accessibilityLabel:isSelected:action:)` | 34 pt capsule for picking one option from a row, in a 44 pt tap area. The chosen one is filled with the label colour, the rest are grey. `accessibilityLabel` lets VoiceOver say more than the title ("November 2026" for "Nov") | `subheadline`, `label`, `systemBackground`, `tertiarySystemFill` |
| `SymbolGrid(items:selectedSystemName:action:)` | Card with a grid of SF Symbols to pick one from, each in a 48 pt tap area. The chosen one is filled with the label colour. The symbols on the New Category sheet | `title3`, `secondarySystemGroupedBackground`, `label`, `systemBackground` |
| `.swipeToDelete(_:action:)` / `.swipeToDeleteContainer()` | Deletes a row in a `ScrollView`: swipe left on iOS 27 and later, press and hold on older versions. The container modifier goes on the `ScrollView` | `systemRed` |
| `.softTopScrollEdge()` | iOS 26's soft blur behind the clock, for a scrolling screen with no bar. Before iOS 26 nothing changes | None |
| `.onScrollDistanceChange(_:)` | Calls back with a `ScrollDistance` as the scroll view inside moves. Needs iOS 18; before that it never calls back | None |
| `.slidesTabBarAway(_:)` | Slides the system tab bar off the bottom of the screen, and back. Needs iOS 18; before that the tab bar stays put | None |
| `.readableWidth()` | 24 pt side margins, and a centred column at most 480 pt wide that stays easy to read on iPad | None |
| `InputField(style:formatter:text:)` | Text field. `.amount(currencySymbol:placeholder:isHighlighted:)`: big amount after the symbol over a 2 pt underline (tint colour when highlighted, for an amount still to type in), decimal keypad. `.row(label:placeholder:)`: label left, value right, for a form card. `.amountRow(label:currencySymbol:placeholder:)`: the same row for an amount, with the symbol right before it and the decimal keypad. An optional `TextInputFormatter` cleans every change; `AmountInputFormatter(locale:fractionDigits:)` keeps digits and one decimal separator, taken from the locale (default `.current`) `.card(placeholder:)`: on its own 56 pt card, with no label beside it. `MaximumLengthFormatter` stops the text at a length. | `extraLargeTitle`, `largeTitle`, `body`, `label`, `secondaryLabel` |
| `.bottomSheet(isPresented:height:onDismiss:content:)` / `.bottomSheet(item:…)` | A sheet with the drag indicator and standard inset. `height: .full` (default) or `.content` (only as tall as the content, and shorter while the keyboard is open, so put tall content in a `ScrollView`). With `item:`, `height` can also be a closure that picks the height for each item. Content that can outgrow the screen calls `.fillsBottomSheet()` to make the sheet full height, and scrolls | — |
| `.blocksDismiss(_:onAttempt:)` | Inside a sheet: while true, swiping down doesn't close it and calls `onAttempt` (to ask "Discard?") | — |

## Chart behaviour

- An in-card switcher between daily bars, a donut by category and a cumulative line compared with last month.
- Today's bar uses `accentGradient`; past bars use `chartBar`.
- Ranges: week, month, year. Opens on bars + Month and remembers the last chart and range.
