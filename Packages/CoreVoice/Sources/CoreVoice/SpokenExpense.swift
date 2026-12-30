import FoundationModels

/// One expense the on-device model picked out of what was said, in the user's own words.
///
/// The model copies the phrases; it doesn't work out values (docs/VOICE.md). For example,
/// "Spent forty-two fifty on dinner at Sakura Sushi on Tuesday" gives what "dinner",
/// amount "forty-two fifty", date "on Tuesday", category "Food & Dining" (from the list given), place "Sakura Sushi".
///
/// `@Generable` lets the model fill in exactly these fields, and each `@Guide` tells it
/// what goes in one.
@available(iOS 26, *)
@Generable
public struct SpokenExpense: Equatable {
    @Guide(description: "The item or service paid for, in the speaker's own words, such as \"dinner\", \"lunch\", \"groceries\", \"furnace\" or \"taxi\". Fill it in even when the same word also names the category. Not the shop or place. Leave it empty only when no item or service was named at all.")
    public let what: String?

    @Guide(description: "The amount exactly as said, such as \"forty-two fifty\", \"$12\" or \"twenty bucks\". Empty if no amount was said.")
    public let amount: String?

    @Guide(description: "When it was spent, exactly as said, such as \"on Tuesday\" or \"yesterday\". Empty if no day was said.")
    public let date: String?

    @Guide(description: "The category from the list given with the sentence that fits best, copied exactly, judged from what was bought or else the place, such as \"Food & Dining\" for dinner, \"Travel\" for a flight, or \"Shopping\" for Home Depot or things for a pet. When an item or place was said, pick the closest category. Never \"Other\": if nothing on the list is close, give the kind of spending as said.")
    public let category: String?

    @Guide(description: "The shop, restaurant or place, exactly as said, such as \"Sakura Sushi\". Empty if no place was said. Never repeat the item or the day here.")
    public let place: String?
}
