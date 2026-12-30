import SaidspendTestSupport
@testable import CoreVoice
import Foundation
import SaidspendRepository
import Testing
@testable import Saidspend

@Suite("Heard expense", .tags(.voice))
struct HeardExpenseTests {
    // MARK: - Amount

    @Test
    func init_showsTheHeardAmountWithTheCurrencysDecimals() {
        // Given
        let separator: String = Locale.current.decimalSeparator ?? "."

        // When
        let sut: HeardExpense = makeSUT(amount: 42.5)

        // Then
        #expect(sut.amountText == "42" + separator + "50")
        #expect(sut.wasAmountHeard)
    }

    @Test
    func init_leavesTheAmountEmpty_whenNoneWasHeard() {
        // When
        let sut: HeardExpense = makeSUT(amount: nil)

        // Then
        #expect(sut.amountText.isEmpty)
        #expect(!sut.wasAmountHeard)
    }

    @Test
    func amountText_setsTheDraftAmount() {
        // Given
        var sut: HeardExpense = makeSUT(amount: nil)
        let separator: String = Locale.current.decimalSeparator ?? "."

        // When
        sut.amountText = "18" + separator + "75"

        // Then
        #expect(sut.draft.amount == Decimal(string: "18.75"))
    }

    // MARK: - When the model failed

    @Test
    func initUnparsedText_putsTheWordsInWhat() {
        // When
        let sut: HeardExpense = makeSUT(unparsedText: Self.spokenText)

        // Then
        #expect(sut.draft.title == Self.spokenText)
        #expect(sut.draft.spokenText == Self.spokenText)
        #expect(sut.draft.source == .voice)
        #expect(sut.isAmountMissing)
    }

    @Test
    func initUnparsedText_isDatedWhenSpeakingStarted() {
        // When
        let sut: HeardExpense = makeSUT(unparsedText: Self.spokenText)

        // Then
        #expect(sut.draft.date == Self.now)
        #expect(sut.date == Self.now)
    }

    // MARK: - From what was said

    @available(iOS 26, *)
    @Test
    func initSpokenExpense_capitalizesWhatAsTheTitle() {
        // When
        let sut: HeardExpense = makeSUT(spokenExpense: dinner(place: "Sakura Sushi"))

        // Then
        #expect(sut.draft.title == "Dinner at home")
    }

    @available(iOS 26, *)
    @Test
    func initSpokenExpense_keepsThePlace() {
        // When
        let sut: HeardExpense = makeSUT(spokenExpense: dinner(place: " Sakura Sushi "))

        // Then
        #expect(sut.draft.place == "Sakura Sushi")
    }

    @available(iOS 26, *)
    @Test
    func initSpokenExpense_leavesThePlaceEmpty_whenNoneWasSaid() {
        // When
        let sut: HeardExpense = makeSUT(spokenExpense: dinner(place: nil))

        // Then
        #expect(sut.draft.place.isEmpty)
    }

    @available(iOS 26, *)
    @Test
    func initSpokenExpense_worksOutTheAmount() {
        // When
        let sut: HeardExpense = makeSUT(spokenExpense: dinner(place: nil))

        // Then
        #expect(sut.draft.amount == Decimal(string: "42.50"))
        #expect(sut.wasAmountHeard)
    }

    @available(iOS 26, *)
    @Test
    func initSpokenExpense_leavesTheAmountEmpty_whenNoneWasSaid() {
        // When
        let sut: HeardExpense = makeSUT(spokenExpense: dinner(place: nil, amount: nil))

        // Then
        #expect(sut.draft.amount == nil)
        #expect(!sut.wasAmountHeard)
    }

    @available(iOS 26, *)
    @Test
    func initSpokenExpense_leavesTheAmountEmpty_forARefund() {
        // When
        let sut: HeardExpense = HeardExpense(
            spokenExpense: dinner(place: nil),
            spokenText: "Got a refund of forty-two fifty for dinner at home",
            now: Self.now
        )

        // Then
        #expect(sut.draft.amount == nil)
        #expect(!sut.wasAmountHeard)
    }

    @available(iOS 26, *)
    @Test
    func initSpokenExpense_worksOutTheDate_andKeepsTheWordsForTheCard() {
        // When
        let sut: HeardExpense = makeSUT(spokenExpense: dinner(place: nil, date: "yesterday"))

        // Then
        let yesterday: Date? = Calendar.current.date(
            from: DateComponents(year: 2026, month: 12, day: 12)
        )
        #expect(sut.date == yesterday)
        #expect(sut.draft.date == yesterday)
        #expect(sut.datePhrase == "yesterday")
    }

    @available(iOS 26, *)
    @Test
    func initSpokenExpense_datesItWhenSpoken_whenNoDateWasSaid() {
        // When
        let sut: HeardExpense = makeSUT(spokenExpense: dinner(place: nil))

        // Then
        #expect(sut.date == Self.now)
        #expect(sut.datePhrase == nil)
    }

    @available(iOS 26, *)
    @Test
    func initSpokenExpense_leavesTheDateEmpty_whenItCantBeRead() {
        // When
        let sut: HeardExpense = makeSUT(spokenExpense: dinner(place: nil, date: "November 31"))

        // Then
        #expect(sut.date == nil)
        #expect(sut.datePhrase == "November 31")
        #expect(!sut.isComplete)
    }

    @available(iOS 26, *)
    @Test
    func pickingADate_fillsInTheDateThatCouldntBeRead() {
        // Given
        var sut: HeardExpense = makeSUT(spokenExpense: dinner(place: nil, date: "November 31"))
        let november30: Date = Self.now.addingTimeInterval(-13 * 24 * 60 * 60)

        // When
        sut.draft.date = november30

        // Then
        #expect(sut.date == november30)
        #expect(sut.isComplete)
    }

    @available(iOS 26, *)
    @Test
    func chooseDate_fillsInTheDate_evenWhenItsTheDayTheDraftHad() {
        // Given
        var sut: HeardExpense = makeSUT(spokenExpense: dinner(place: nil, date: "November 31"))

        // When
        sut.choose(date: sut.draft.date)

        // Then
        #expect(sut.date == Self.now)
        #expect(sut.isComplete)
        #expect(!sut.wasDateRead)
    }

    @Test
    func missingFields_areReported_untilTheyAreFilledIn() {
        // Given
        var sut: HeardExpense = HeardExpense(
            draft: ExpenseDraft(currencyCode: "USD"),
            wasDateRead: false
        )
        #expect(sut.isTitleMissing)
        #expect(sut.isAmountMissing)
        #expect(sut.isDateMissing)

        // When
        sut.draft.title = "Dinner"
        sut.amountText = "18"
        sut.choose(date: sut.draft.date)

        // Then
        #expect(!sut.isTitleMissing)
        #expect(!sut.isAmountMissing)
        #expect(!sut.isDateMissing)
        #expect(sut.isComplete)
    }

    @available(iOS 26, *)
    @Test
    func initSpokenExpense_leavesTheAmountEmpty_whenTheModelMadeOneUp() {
        // When
        let sut: HeardExpense = HeardExpense(
            spokenExpense: dinner(place: nil, amount: "forty-two fifty", date: "November 30"),
            spokenText: "Dinner at home on November 30",
            now: Self.now
        )

        // Then
        #expect(sut.draft.amount == nil)
        #expect(!sut.wasAmountHeard)
    }

    @available(iOS 26, *)
    @Test
    func initSpokenExpense_leavesTheAmountEmpty_whenItsTheDayOfTheDate() {
        // When
        let sut: HeardExpense = HeardExpense(
            spokenExpense: dinner(place: nil, amount: "30", date: "November 30"),
            spokenText: "Dinner at home on November 30",
            now: Self.now
        )

        // Then
        #expect(sut.draft.amount == nil)
        #expect(!sut.wasAmountHeard)
    }

    @available(iOS 26, *)
    @Test
    func initSpokenExpense_keepsAnAmountThatWasSaid_inAnyCase() {
        // When
        let sut: HeardExpense = HeardExpense(
            spokenExpense: dinner(place: nil, amount: "forty-two fifty", date: "November 30"),
            spokenText: "Forty-two fifty for dinner at home on November 30",
            now: Self.now
        )

        // Then
        #expect(sut.draft.amount == 42.5)
    }

    @available(iOS 26, *)
    @Test(arguments: [
        ("three hundred dollars", "Taxi around $300."),
        ("$300", "Taxi around three hundred dollars"),
    ])
    func initSpokenExpense_keepsAnAmountThatWasSaidAnotherWay(amount: String, spokenText: String) {
        // When
        let sut: HeardExpense = HeardExpense(
            spokenExpense: SpokenExpense(
                what: "taxi",
                amount: amount,
                date: nil,
                category: nil,
                place: nil
            ),
            spokenText: spokenText,
            now: Self.now
        )

        // Then
        #expect(sut.draft.amount == 300)
    }

    @available(iOS 26, *)
    @Test
    func initSpokenExpense_usesThePlaceForWhat_whenTheModelMadeWhatUp() {
        // When
        let sut: HeardExpense = HeardExpense(
            spokenExpense: SpokenExpense(
                what: "Money",
                amount: "200 dollars",
                date: nil,
                category: nil,
                place: "Home Depot"
            ),
            spokenText: "200 dollars at Home Depot",
            now: Self.now
        )

        // Then
        #expect(sut.draft.title == "Home Depot")
        #expect(sut.draft.place == "Home Depot")
    }

    @available(iOS 26, *)
    @Test
    func initSpokenExpense_leavesWhatEmpty_whenNeitherWhatNorAPlaceWasSaid() {
        // When
        let sut: HeardExpense = HeardExpense(
            spokenExpense: SpokenExpense(
                what: nil,
                amount: "200 dollars",
                date: nil,
                category: nil,
                place: nil
            ),
            spokenText: "200 dollars",
            now: Self.now
        )

        // Then
        #expect(sut.draft.title.isEmpty)
        #expect(sut.isTitleMissing)
    }

    @available(iOS 26, *)
    @Test
    func initSpokenExpense_keepsWhat_whenItsWordsWereSaid_inAnyCaseOrPunctuation() {
        // When
        let sut: HeardExpense = HeardExpense(
            spokenExpense: SpokenExpense(
                what: "taxi to the airport",
                amount: nil,
                date: nil,
                category: nil,
                place: nil
            ),
            spokenText: "Taxi to the airport, forty dollars",
            now: Self.now
        )

        // Then
        #expect(sut.draft.title == "Taxi to the airport")
    }

    @available(iOS 26, *)
    @Test
    func initSpokenExpense_marksItAsVoiceWithWhatWasSaid() {
        // When
        let sut: HeardExpense = makeSUT(spokenExpense: dinner(place: nil))

        // Then
        #expect(sut.draft.source == .voice)
        #expect(sut.draft.spokenText == Self.spokenText)
    }

    @available(iOS 26, *)
    @Test(arguments: ["200 dollars", "November 30"])
    func initSpokenExpense_usesThePlaceForWhat_whenWhatIsOnlyTheAmountOrDate(what: String) {
        // When
        let sut: HeardExpense = HeardExpense(
            spokenExpense: SpokenExpense(
                what: what,
                amount: "200 dollars",
                date: "November 30",
                category: nil,
                place: "Home Depot"
            ),
            spokenText: "200 dollars on November 30 at Home Depot",
            now: Self.now
        )

        // Then
        #expect(sut.draft.title == "Home Depot")
    }

    // MARK: - Place

    @available(iOS 26, *)
    @Test(arguments: ["N/A", "Saturday", "on Saturday", "Internet bill", "internet"])
    func initSpokenExpense_leavesThePlaceEmpty_whenTheModelOnlyFilledItIn(place: String) {
        // When
        let sut: HeardExpense = HeardExpense(
            spokenExpense: SpokenExpense(
                what: "Internet bill",
                amount: "$70",
                date: "on Saturday",
                category: nil,
                place: place
            ),
            spokenText: "Internet bill $70 on Saturday",
            now: Self.now
        )

        // Then
        #expect(sut.draft.title == "Internet bill")
        #expect(sut.draft.place.isEmpty)
    }

    @available(iOS 26, *)
    @Test(arguments: [
        ("flight to Chicago", "Chicago", "Flight to Chicago, $340"),
        ("Uber to the airport", "airport", "Uber to the airport, 38 bucks"),
        ("Home Depot", "Home Depot", "200 dollars at Home Depot"),
    ])
    func initSpokenExpense_keepsAPlaceThatRepeatsWhat_whenSaidAsAPlace(
        what: String,
        place: String,
        spokenText: String
    ) {
        // When
        let sut: HeardExpense = HeardExpense(
            spokenExpense: SpokenExpense(
                what: what,
                amount: nil,
                date: nil,
                category: nil,
                place: place
            ),
            spokenText: spokenText,
            now: Self.now
        )

        // Then
        #expect(sut.draft.place == place)
    }

    // MARK: - Category

    @available(iOS 26, *)
    @Test(arguments: ["yesterday", "spent"])
    func initSpokenExpense_usesOther_whenThereWasNothingToJudgeTheCategoryFrom(what: String) {
        // When
        let sut: HeardExpense = HeardExpense(
            spokenExpense: SpokenExpense(
                what: what,
                amount: "$75",
                date: "yesterday",
                category: "Food & Dining",
                place: nil
            ),
            spokenText: "Spent $75 yesterday",
            now: Self.now,
            categories: [Self.foodAndDining, Self.other]
        )

        // Then
        #expect(sut.draft.title.isEmpty)
        #expect(sut.draft.categoryID == Self.other.id)
        #expect(sut.draft.notes.isEmpty)
    }

    @available(iOS 26, *)
    @Test
    func initSpokenExpense_usesTheCategoryTheModelChose_ignoringCase() {
        // When
        let sut: HeardExpense = makeSUT(spokenExpense: dinner(place: nil, category: "food & dining"))

        // Then
        #expect(sut.draft.categoryID == Self.foodAndDining.id)
        #expect(sut.draft.notes.isEmpty)
    }

    @available(iOS 26, *)
    @Test
    func initSpokenExpense_usesOtherWithTheSpokenWordInNotes_whenItsNotOneOfTheUsersCategories() {
        // When
        let sut: HeardExpense = makeSUT(spokenExpense: dinner(place: nil, category: "pets"))

        // Then
        #expect(sut.draft.categoryID == Self.other.id)
        #expect(sut.draft.notes == "pets")
    }

    @available(iOS 26, *)
    @Test(arguments: [nil, "Other"])
    func initSpokenExpense_usesOtherWithEmptyNotes_whenNoneOrOtherWasChosen(category: String?) {
        // When
        let sut: HeardExpense = makeSUT(spokenExpense: dinner(place: nil, category: category))

        // Then
        #expect(sut.draft.categoryID == Self.other.id)
        #expect(sut.draft.notes.isEmpty)
    }

    // MARK: - Foreign currency

    @available(iOS 26, *)
    @Test
    func initSpokenExpense_keepsTheAmountAndNotesTheWords_whenTheCurrencyIsForeign() {
        // When
        let sut: HeardExpense = makeSUT(foreignAmount: "thirty euros", category: "Food & Dining")

        // Then
        #expect(sut.draft.amount == 30)
        #expect(sut.draft.currencyCode == "CAD")
        #expect(sut.draft.notes == "Said as thirty euros")
    }

    @available(iOS 26, *)
    @Test
    func initSpokenExpense_notesBothTheCategoryAndTheCurrency_whenNeitherIsTheUsers() {
        // When
        let sut: HeardExpense = makeSUT(foreignAmount: "thirty euros", category: "pets")

        // Then
        #expect(sut.draft.notes == "pets. Said as thirty euros")
    }

    // MARK: - Helpers

    private static let foodAndDining: ExpenseCategory = ExpenseCategory(
        name: "Food & Dining",
        symbolName: "fork.knife",
        sortOrder: 0,
        builtIn: .foodAndDining
    )

    private static let other: ExpenseCategory = ExpenseCategory(
        name: "Other",
        symbolName: "ellipsis",
        sortOrder: 8,
        builtIn: .other
    )

    private static let spokenText: String = "Spent forty-two fifty on dinner at home"

    // Sunday 13 December 2026, in the user's time zone.
    private static let now: Date = Calendar.current.date(
        from: DateComponents(year: 2026, month: 12, day: 13, hour: 15, minute: 30)
    ) ?? .now

    @available(iOS 26, *)
    private func makeSUT(spokenExpense: SpokenExpense) -> HeardExpense {
        HeardExpense(
            spokenExpense: spokenExpense,
            spokenText: Self.spokenText,
            now: Self.now,
            categories: [Self.foodAndDining, Self.other]
        )
    }

    @available(iOS 26, *)
    private func dinner(
        place: String?,
        amount: String? = "forty-two fifty",
        date: String? = nil,
        category: String? = "dinner"
    ) -> SpokenExpense {
        SpokenExpense(
            what: " dinner at home",
            amount: amount,
            date: date,
            category: category,
            place: place
        )
    }

    @available(iOS 26, *)
    private func makeSUT(
        foreignAmount: String,
        category: String
    ) -> HeardExpense {
        HeardExpense(
            spokenExpense: dinner(
                place: nil,
                amount: foreignAmount,
                category: category
            ),
            spokenText: "Spent \(foreignAmount) on dinner at home",
            now: Self.now,
            categories: [Self.foodAndDining, Self.other],
            currencyCode: "CAD"
        )
    }

    private func makeSUT(unparsedText: String) -> HeardExpense {
        HeardExpense(
            unparsedText: unparsedText,
            now: Self.now
        )
    }

    private func makeSUT(amount: Decimal?) -> HeardExpense {
        HeardExpense(
            draft: ExpenseDraft(
                title: "Dinner",
                amount: amount,
                currencyCode: "USD"
            )
        )
    }
}
