/// One expense as the parser heard it, every value still the words that were said.
/// For example: what "Dinner", amount "forty-two fifty", date "on Tuesday",
/// category "dinner", place "Sakura Sushi". Turning these into a `Decimal`, a `Date`
/// and one of the user's categories is #34.
struct SpokenExpense: Equatable {
    var what: String
    var amount: String?
    var date: String?
    var category: String?
    var place: String?
}
