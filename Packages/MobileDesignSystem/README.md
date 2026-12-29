# MobileDesignSystem

The Saidspend design system as a Swift package: the twelve text styles, 40 colour tokens, the Dusk gradients and the bundled fonts. It has no dependencies.

- iOS 17+, Swift 6 tools
- One library product: `MobileDesignSystem`
- Source of truth for values: [docs/DESIGN_SYSTEM.md](../../docs/DESIGN_SYSTEM.md) and the design canvas

## Add it to the app (local package)

The package lives in `Packages/MobileDesignSystem` and is already set up in this repo:

1. `Saidspend.xcworkspace` lists the package folder as a top-level member, so Xcode shows its files and tests.
2. The **Saidspend** target links the `MobileDesignSystem` library (target ▸ General ▸ Frameworks, Libraries, and Embedded Content).

Don't also add it with **File → Add Package Dependencies… → Add Local…**. A package listed both in the workspace and as a project dependency shows up empty in Xcode's navigator.

Then register the fonts once at launch:

```swift
import MobileDesignSystem

@main
struct SaidspendApp: App {
    init() {
        DesignSystem.registerFonts()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
```

## Use it

```swift
import MobileDesignSystem

// Text styles: Apple's names, Apple's default sizes, scale with Dynamic Type
Text("November").textStyle(.largeTitle())
Text("Sakura Sushi").textStyle(.body(lineLimit: 1))
Text("Filled on-device").textStyle(.caption1(color: .secondaryLabel))

// Swap the font family for one view or a whole container, like .fontDesign
Text("Today").textStyle(.subheadline()).textDesign(.brand)
VStack { … }.textDesign(.mono)

// Colours: light and dark built in
.foregroundStyle(.secondaryLabel)
.background(.secondarySystemBackground, in: .rect(cornerRadius: 20))
Color.separator   // write Color.separator; SwiftUI already has a .separator style

// Gradients
Circle().fill(.accentGradient)
Rectangle().fill(.backgroundWash)
BarMark(...).foregroundStyle(Gradient.accentGradient)   // Swift Charts
```

To check everything at once, show `DesignSystemCatalog()` in a preview or the Developer screen.

### Text styles

| Style | Design | Size / line height |
| --- | --- | --- |
| `extraLargeTitle` | brand (Archivo Expanded ExtraBold) | 52 / 52 |
| `largeTitle` | brand, uppercase | 34 / 41 |
| `title1` | brand | 28 / 34 |
| `title2` | brand, uppercase | 22 / 28 |
| `title3` | brand (Archivo Expanded Bold) | 20 / 25 |
| `headline` | system (SF Pro Semibold) | 17 / 22 |
| `body` | system | 17 / 22 |
| `callout` | system | 16 / 21 |
| `subheadline` | system (Semibold) | 15 / 20 |
| `footnote` | system | 13 / 18 |
| `caption1` | system | 12 / 16 |
| `caption2` | mono (JetBrains Mono SemiBold), uppercase | 11 / 13 |

At accessibility Dynamic Type sizes, brand headings switch to normal-width SF Pro and grow more slowly, so wide text doesn't overflow.

## How it works

- **Colours** are defined in code (`ColorToken`) as dynamic colours with a light and a dark value, instead of an asset catalog. That avoids `Bundle.module` lookups and clashes with Xcode's generated asset symbols in the app. Each token is available as `Color.name` and as `.name` wherever a `ShapeStyle` is expected.
- **Fonts** live in `Resources/Fonts` and are registered with Core Text, because a package can't use the app's `UIAppFonts` key. Text styles register them on first use too, and fall back to system fonts if a file is missing.
- **Text styles** compute their point size and line height with `UIFontMetrics` for the current `dynamicTypeSize`, then apply font, tracking, line spacing and case.

### Naming notes

- The solid Dusk accent is `tintColor` (UIKit's name for it), because SwiftUI's `Color.accentColor` and Xcode's generated `Color.accent` are taken. Set it as the app tint by giving `AccentColor` in the app's asset catalog the same values. A `.tint(.tintColor)` on the whole app would also colour alert buttons, which are hard to read in it.
- `separator` has no leading-dot `ShapeStyle` shortcut, because SwiftUI already has `.separator`. Use `Color.separator`.

## Tests

Swift Testing, run on an iOS simulator (the package uses UIKit):

```sh
xcodebuild test -scheme MobileDesignSystem -destination 'platform=iOS Simulator,name=iPhone 17'
```

Or open `Package.swift` in Xcode and press ⌘U.

## Moving it to its own repo later

The package has no paths back into the app, so it can move as is:

1. Move the `MobileDesignSystem` folder out of this repo, then `git init` it, or extract it with history using `git subtree split --prefix=MobileDesignSystem`.
2. Push it to GitHub and tag a version, for example `0.1.0`.
3. In the app, remove the local package and add the GitHub URL with **Up to Next Major Version**.

## Licences

Archivo and JetBrains Mono are under the SIL Open Font License 1.1. Their licence files sit next to the fonts in `Resources/Fonts`.
