/// Cleans the text of an `InputField` on every change, typed or pasted.
/// Return the text the field should hold; return it unchanged to accept the edit.
public protocol TextInputFormatter: Sendable {
    func format(_ text: String) -> String
}
