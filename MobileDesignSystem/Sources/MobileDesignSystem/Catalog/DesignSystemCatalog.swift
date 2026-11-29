import SwiftUI

/// A scrolling sheet of every text style, colour token and gradient.
///
/// Use it in previews, or drop it into the debug-only Developer screen to check the design system
/// on a real device in light, dark and every Dynamic Type size.
public struct DesignSystemCatalog: View {
    public init() {}

    public var body: some View {
        List {
            Section {
                ForEach(Array(AppTextStyle.allStyles.enumerated()), id: \.offset) { _, style in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(style.name)
                            .textStyle(.caption2(color: .secondaryLabel))
                        Text(sample(for: style))
                            .textStyle(style)
                    }
                    .padding(.vertical, 4)
                }
            } header: {
                Text("Text styles")
            }

            Section {
                swatch("accentGradient", fill: AnyShapeStyle(.accentGradient))
                swatch("backgroundWash", fill: AnyShapeStyle(.backgroundWash))
            } header: {
                Text("Gradients")
            }

            Section {
                ForEach(ColorToken.allCases, id: \.self) { token in
                    swatch(token.rawValue, fill: AnyShapeStyle(token.color))
                }
            } header: {
                Text("Colour tokens")
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color.systemBackground)
    }

    private func swatch(_ name: String, fill: AnyShapeStyle) -> some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 8)
                .fill(fill)
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.opaqueSeparator))
                .frame(width: 44, height: 32)
            Text(name)
                .textStyle(.body())
        }
    }

    private func sample(for style: AppTextStyle) -> String {
        switch style {
        case .extraLargeTitle: "$42.50"
        case .largeTitle: "November"
        case .title1: "Say it. It's saved."
        case .title2: "Dinner"
        case .title3: "“$5 coffee at Corner Café”"
        case .headline: "Check before saving"
        case .body: "Sakura Sushi"
        case .callout: "Add your first expense to start the chart."
        case .subheadline: "Coffee & croissant"
        case .footnote: "Date from “on Tuesday”."
        case .caption1: "Filled on-device"
        case .caption2: "Sat, Nov 28 · Day 28 of 30"
        }
    }
}

#Preview("Light") {
    DesignSystemCatalog()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    DesignSystemCatalog()
        .preferredColorScheme(.dark)
}

#Preview("Accessibility size") {
    DesignSystemCatalog()
        .environment(\.dynamicTypeSize, .accessibility2)
}
