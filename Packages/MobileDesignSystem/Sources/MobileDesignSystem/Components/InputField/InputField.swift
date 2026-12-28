import SwiftUI

/// A text field in one of the design system's input styles. The style only sets the look;
/// pass a `TextInputFormatter` to clean what gets typed or pasted.
///
/// ```swift
/// InputField(
///     style: .amount(currencySymbol: "$"),
///     formatter: AmountInputFormatter(fractionDigits: 2),
///     text: $amountText
/// )
/// InputField(style: .row(label: "What", placeholder: "Optional"), text: $title)
/// ```
public struct InputField: View {
    public enum Style: Sendable {
        /// A big `extraLargeTitle` amount after the currency symbol, over a 2 pt underline,
        /// with the decimal keypad. Pair it with `AmountInputFormatter`. `isHighlighted`
        /// draws the underline in the tint colour, for an amount that still has to be typed in.
        case amount(currencySymbol: String, placeholder: String = "0", isHighlighted: Bool = false)
        /// A `body` label on the left and the value on the right, as in a form card row.
        case row(label: String, placeholder: String)
        /// A `row` for an amount: the currency symbol sits right before it, with the decimal
        /// keypad. Pair it with `AmountInputFormatter`.
        case amountRow(label: String, currencySymbol: String, placeholder: String = "0")
        /// A `body` field on its own card, 56 pt tall, for a value with no label beside it.
        case card(placeholder: String)
    }

    private let style: Style
    private let formatter: (any TextInputFormatter)?
    @Binding private var text: String
    @FocusState private var isFocused: Bool

    public init(
        style: Style,
        formatter: (any TextInputFormatter)? = nil,
        text: Binding<String>
    ) {
        self.style = style
        self.formatter = formatter
        _text = text
    }

    public var body: some View {
        field
            .onChange(of: text) { _, newValue in
                guard let formatter else {
                    return
                }
                let formatted: String = formatter.format(newValue)
                if formatted != newValue {
                    text = formatted
                }
            }
    }

    @ViewBuilder
    private var field: some View {
        switch style {
        case let .amount(currencySymbol, placeholder, isHighlighted):
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(verbatim: currencySymbol)
                    .textStyle(.largeTitle(color: .secondaryLabel))
                    .accessibilityHidden(true)
                TextField(placeholder, text: $text)
                    .keyboardType(.decimalPad)
                    .textStyle(.extraLargeTitle())
            }
            .padding(.bottom, 6)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(isHighlighted ? Color.tintColor : Color.label)
                    .frame(height: 2)
            }
        case let .row(label, placeholder):
            HStack(spacing: 12) {
                Text(verbatim: label)
                    .textStyle(.body())
                TextField(placeholder, text: $text)
                    .textStyle(.body())
                    .multilineTextAlignment(.trailing)
                    .accessibilityLabel(label)
            }
        case let .amountRow(label, currencySymbol, placeholder):
            HStack(spacing: 0) {
                Text(verbatim: label)
                Spacer(minLength: 12)
                Text(verbatim: currencySymbol)
                    .accessibilityHidden(true)
                // Only as wide as the amount, so the symbol stays right beside it.
                TextField(placeholder, text: $text)
                    .keyboardType(.decimalPad)
                    .fixedSize()
                    .focused($isFocused)
                    .accessibilityLabel(label)
            }
            .textStyle(.body())
            .contentShape(.rect)
            .onTapGesture {
                isFocused = true
            }
        case let .card(placeholder):
            TextField(placeholder, text: $text)
                .textStyle(.body())
                .accessibilityLabel(placeholder)
                .padding(.horizontal, 16)
                .frame(minHeight: 56)
                .background(.secondarySystemGroupedBackground, in: .rect(cornerRadius: 26))
        }
    }
}

#Preview("Light") {
    @Previewable @State var amount: String = ""
    @Previewable @State var title: String = ""
    VStack(spacing: 24) {
        InputField(
            style: .amount(currencySymbol: "$"),
            formatter: AmountInputFormatter(),
            text: $amount
        )
        InputField(style: .row(label: "What", placeholder: "Optional"), text: $title)
            .padding()
            .background(.secondarySystemGroupedBackground, in: .rect(cornerRadius: 26))
        InputField(style: .card(placeholder: "Name"), text: $title)
    }
    .padding()
    .background(Color.systemBackground)
}

#Preview("Dark") {
    @Previewable @State var amount: String = "18.75"
    @Previewable @State var title: String = "Taxi home"
    VStack(spacing: 24) {
        InputField(
            style: .amount(currencySymbol: "$"),
            formatter: AmountInputFormatter(),
            text: $amount
        )
        InputField(style: .row(label: "What", placeholder: "Optional"), text: $title)
            .padding()
            .background(.secondarySystemGroupedBackground, in: .rect(cornerRadius: 26))
        InputField(style: .card(placeholder: "Name"), text: $title)
    }
    .padding()
    .background(Color.systemBackground)
    .preferredColorScheme(.dark)
}
