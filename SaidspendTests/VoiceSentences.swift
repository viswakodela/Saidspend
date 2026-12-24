import Foundation
import Testing

/// One thing said out loud, and every expense the confirm card should show for it, in the
/// order they were said.
nonisolated struct VoiceSentence: CustomTestStringConvertible, Sendable {
    let text: String
    let expenses: [ExpectedExpense]

    var testDescription: String {
        text
    }
}

nonisolated struct ExpectedExpense: Sendable {
    /// Nil when the card should ask for it: none was said, or it's a refund.
    let amount: Decimal?
    /// What the card's What may say, lowercased and without a leading "a" or "the", such as
    /// ["dinner"]. More than one when either is fair: "groceries at Trader Joe's" can come
    /// back as either. [""] when it should stay empty.
    let whats: Set<String>
    /// What the card's Place may say. "" allows no place.
    let places: Set<String>
    /// The names of the categories that fit, such as ["Food & Dining"]. More than one when
    /// either is fair: a furnace from Home Depot is Shopping or Bills & Utilities.
    let categories: Set<String>
    /// Nil when the date can't be read, so the card should ask for it.
    let day: Day?
}

nonisolated struct Day: Equatable, Sendable {
    let year: Int
    let month: Int
    let day: Int

    init(
        _ year: Int,
        _ month: Int,
        _ day: Int
    ) {
        self.year = year
        self.month = month
        self.day = day
    }
}

// Said on Sunday 13 December 2026, so "Tuesday" is 8 December.

/// Use these while changing the model's instructions or guides.
nonisolated let tuningSentences: [VoiceSentence] = [
    VoiceSentence(
        text: "Spent forty-two fifty on dinner at Sakura Sushi on Tuesday",
        expenses: [
            ExpectedExpense(
                amount: Decimal(string: "42.50"),
                whats: ["dinner"],
                places: ["Sakura Sushi"],
                categories: ["Food & Dining"],
                day: Day(2026, 12, 8)
            ),
        ]
    ),
    VoiceSentence(
        text: "Dinner at Sakura Sushi on Tuesday",
        expenses: [
            ExpectedExpense(
                amount: nil,
                whats: ["dinner"],
                places: ["Sakura Sushi"],
                categories: ["Food & Dining"],
                day: Day(2026, 12, 8)
            ),
        ]
    ),
    VoiceSentence(
        text: "200 dollars on November 30 at Home Depot",
        expenses: [
            ExpectedExpense(
                amount: 200,
                whats: ["home depot"],
                places: ["Home Depot"],
                categories: ["Shopping"],
                day: Day(2026, 11, 30)
            ),
        ]
    ),
    VoiceSentence(
        text: "November 30 at airport for the taxi around $300.",
        expenses: [
            ExpectedExpense(
                amount: 300,
                whats: ["taxi"],
                places: ["airport"],
                categories: ["Transport"],
                day: Day(2026, 11, 30)
            ),
        ]
    ),
    VoiceSentence(
        text: "Hundred dollars on November 31 for furnace at Home Depot",
        expenses: [
            ExpectedExpense(
                amount: 100,
                whats: ["furnace"],
                places: ["Home Depot"],
                categories: ["Shopping", "Bills & Utilities"],
                day: nil
            ),
        ]
    ),
    VoiceSentence(
        text: "Coffee yesterday",
        expenses: [
            ExpectedExpense(
                amount: nil,
                whats: ["coffee"],
                places: [""],
                categories: ["Food & Dining"],
                day: Day(2026, 12, 12)
            ),
        ]
    ),
    VoiceSentence(
        text: "Twenty bucks for lunch",
        expenses: [
            ExpectedExpense(
                amount: 20,
                whats: ["lunch"],
                places: [""],
                categories: ["Food & Dining"],
                day: Day(2026, 12, 13)
            ),
        ]
    ),
    VoiceSentence(
        text: "45 dollars on groceries at Trader Joe's yesterday",
        expenses: [
            ExpectedExpense(
                amount: 45,
                whats: ["groceries", "trader joe's"],
                places: ["Trader Joe's"],
                categories: ["Groceries"],
                day: Day(2026, 12, 12)
            ),
        ]
    ),
    VoiceSentence(
        text: "I just grabbed a coffee for four seventy-five at Blue Bottle",
        expenses: [
            ExpectedExpense(
                amount: Decimal(string: "4.75"),
                whats: ["coffee"],
                places: ["Blue Bottle"],
                categories: ["Food & Dining"],
                day: Day(2026, 12, 13)
            ),
        ]
    ),
    VoiceSentence(
        text: "Paid $1,249.99 for a new laptop at Best Buy yesterday",
        expenses: [
            ExpectedExpense(
                amount: Decimal(string: "1249.99"),
                whats: ["laptop", "new laptop"],
                places: ["Best Buy"],
                categories: ["Shopping"],
                day: Day(2026, 12, 12)
            ),
        ]
    ),
    VoiceSentence(
        text: "Rent was twenty-two hundred on the first",
        expenses: [
            ExpectedExpense(
                amount: 2200,
                whats: ["rent"],
                places: [""],
                categories: ["Bills & Utilities"],
                day: Day(2026, 12, 1)
            ),
        ]
    ),
    VoiceSentence(
        text: "Fifty cents for parking",
        expenses: [
            ExpectedExpense(
                amount: Decimal(string: "0.50"),
                whats: ["parking"],
                places: [""],
                categories: ["Transport"],
                day: Day(2026, 12, 13)
            ),
        ]
    ),
    VoiceSentence(
        text: "Twelve dollars and eighty cents for a sandwich at Subway this morning",
        expenses: [
            ExpectedExpense(
                amount: Decimal(string: "12.80"),
                whats: ["sandwich"],
                places: ["Subway"],
                categories: ["Food & Dining"],
                day: Day(2026, 12, 13)
            ),
        ]
    ),
    VoiceSentence(
        text: "Gas was $58.20 at Shell on Friday",
        expenses: [
            ExpectedExpense(
                amount: Decimal(string: "58.20"),
                whats: ["gas"],
                places: ["Shell"],
                categories: ["Transport"],
                day: Day(2026, 12, 11)
            ),
        ]
    ),
    VoiceSentence(
        text: "Electric bill, a hundred and thirty-two dollars",
        expenses: [
            ExpectedExpense(
                amount: 132,
                whats: ["electric bill"],
                places: [""],
                categories: ["Bills & Utilities"],
                day: Day(2026, 12, 13)
            ),
        ]
    ),
    VoiceSentence(
        text: "Netflix fifteen forty-nine",
        expenses: [
            ExpectedExpense(
                amount: Decimal(string: "15.49"),
                whats: ["netflix"],
                places: ["", "Netflix"],
                categories: ["Entertainment", "Bills & Utilities"],
                day: Day(2026, 12, 13)
            ),
        ]
    ),
    VoiceSentence(
        text: "Uber to the airport last night, 38 bucks",
        expenses: [
            ExpectedExpense(
                amount: 38,
                whats: ["uber", "uber to the airport"],
                places: ["", "airport", "the airport"],
                categories: ["Transport", "Travel"],
                day: Day(2026, 12, 12)
            ),
        ]
    ),
    VoiceSentence(
        text: "Flight to Chicago, three hundred and forty dollars",
        expenses: [
            ExpectedExpense(
                amount: 340,
                whats: ["flight", "flight to chicago"],
                places: ["", "Chicago"],
                categories: ["Travel"],
                day: Day(2026, 12, 13)
            ),
        ]
    ),
    VoiceSentence(
        text: "Spent about 1.5k on a couch at Ikea last Saturday",
        expenses: [
            ExpectedExpense(
                amount: 1500,
                whats: ["couch"],
                places: ["Ikea"],
                categories: ["Shopping"],
                day: Day(2026, 12, 12)
            ),
        ]
    ),
    VoiceSentence(
        text: "Groceries at Whole Foods $86.14",
        expenses: [
            ExpectedExpense(
                amount: Decimal(string: "86.14"),
                whats: ["groceries"],
                places: ["Whole Foods"],
                categories: ["Groceries"],
                day: Day(2026, 12, 13)
            ),
        ]
    ),
    VoiceSentence(
        text: "Dinner with Sam at Olive Garden, sixty-four bucks, three days ago",
        expenses: [
            ExpectedExpense(
                amount: 64,
                whats: ["dinner", "dinner with sam"],
                places: ["Olive Garden"],
                categories: ["Food & Dining"],
                day: Day(2026, 12, 10)
            ),
        ]
    ),
    VoiceSentence(
        text: "Picked up a prescription at CVS for 25 dollars on Wednesday",
        expenses: [
            ExpectedExpense(
                amount: 25,
                whats: ["prescription"],
                places: ["CVS"],
                categories: ["Health"],
                day: Day(2026, 12, 9)
            ),
        ]
    ),
    VoiceSentence(
        text: "Movie tickets for $32 on Saturday",
        expenses: [
            ExpectedExpense(
                amount: 32,
                whats: ["movie tickets"],
                places: [""],
                categories: ["Entertainment"],
                day: Day(2026, 12, 12)
            ),
        ]
    ),
    VoiceSentence(
        text: "Haircut forty dollars on Thursday",
        expenses: [
            ExpectedExpense(
                amount: 40,
                whats: ["haircut"],
                places: [""],
                categories: ["Health", "Shopping", "Other"],
                day: Day(2026, 12, 10)
            ),
        ]
    ),
    VoiceSentence(
        text: "Paid $1,200 for income tax",
        expenses: [
            ExpectedExpense(
                amount: 1200,
                whats: ["income tax"],
                places: [""],
                categories: ["Bills & Utilities", "Other"],
                day: Day(2026, 12, 13)
            ),
        ]
    ),
    VoiceSentence(
        text: "Lunch at Chipotle",
        expenses: [
            ExpectedExpense(
                amount: nil,
                whats: ["lunch"],
                places: ["Chipotle"],
                categories: ["Food & Dining"],
                day: Day(2026, 12, 13)
            ),
        ]
    ),
    VoiceSentence(
        text: "Thirty dollars at Target",
        expenses: [
            ExpectedExpense(
                amount: 30,
                whats: ["target"],
                places: ["Target"],
                categories: ["Shopping", "Groceries"],
                day: Day(2026, 12, 13)
            ),
        ]
    ),
    VoiceSentence(
        text: "Spent $75 yesterday",
        expenses: [
            ExpectedExpense(
                amount: 75,
                whats: [""],
                places: [""],
                categories: ["Other"],
                day: Day(2026, 12, 12)
            ),
        ]
    ),
    VoiceSentence(
        text: "Got a refund of $45 from Amazon",
        expenses: [
            ExpectedExpense(
                amount: nil,
                whats: ["refund", "amazon"],
                places: ["Amazon"],
                categories: ["Shopping", "Other"],
                day: Day(2026, 12, 13)
            ),
        ]
    ),
    VoiceSentence(
        text: "Dentist on December 1st, two hundred and ten dollars",
        expenses: [
            ExpectedExpense(
                amount: 210,
                whats: ["dentist"],
                places: ["", "Dentist"],
                categories: ["Health"],
                day: Day(2026, 12, 1)
            ),
        ]
    ),
    VoiceSentence(
        text: "Brunch on Sunday for $41",
        expenses: [
            ExpectedExpense(
                amount: 41,
                whats: ["brunch"],
                places: [""],
                categories: ["Food & Dining"],
                day: Day(2026, 12, 6)
            ),
        ]
    ),
    VoiceSentence(
        text: "Concert tickets on Black Friday, $120",
        expenses: [
            ExpectedExpense(
                amount: 120,
                whats: ["concert tickets"],
                places: [""],
                categories: ["Entertainment"],
                day: nil
            ),
        ]
    ),
    VoiceSentence(
        text: "Dog food a couple of days ago, $54",
        expenses: [
            ExpectedExpense(
                amount: 54,
                whats: ["dog food"],
                places: [""],
                categories: ["Shopping", "Groceries", "Other"],
                day: Day(2026, 12, 11)
            ),
        ]
    ),
    VoiceSentence(
        text: "Internet bill $70 last week",
        expenses: [
            ExpectedExpense(
                amount: 70,
                whats: ["internet bill"],
                places: [""],
                categories: ["Bills & Utilities"],
                day: nil
            ),
        ]
    ),
    VoiceSentence(
        text: "Twelve dollars for lunch and five dollars for coffee",
        expenses: [
            ExpectedExpense(
                amount: 12,
                whats: ["lunch"],
                places: [""],
                categories: ["Food & Dining"],
                day: Day(2026, 12, 13)
            ),
            ExpectedExpense(
                amount: 5,
                whats: ["coffee"],
                places: [""],
                categories: ["Food & Dining"],
                day: Day(2026, 12, 13)
            ),
        ]
    ),
    VoiceSentence(
        text: "Yesterday I spent $40 on gas and $95 on groceries at Costco",
        expenses: [
            ExpectedExpense(
                amount: 40,
                whats: ["gas"],
                places: ["", "Costco"],
                categories: ["Transport"],
                day: Day(2026, 12, 12)
            ),
            ExpectedExpense(
                amount: 95,
                whats: ["groceries"],
                places: ["Costco"],
                categories: ["Groceries"],
                day: Day(2026, 12, 12)
            ),
        ]
    ),
    VoiceSentence(
        text: "Spent thirty euros on lunch yesterday",
        expenses: [
            ExpectedExpense(
                amount: 30,
                whats: ["lunch"],
                places: [""],
                categories: ["Food & Dining"],
                day: Day(2026, 12, 12)
            ),
        ]
    ),
]

/// Only for judging a finished change. Never adjust the instructions to fix one of these: they
/// show whether a change helps sentences it wasn't tuned on.
nonisolated let heldBackSentences: [VoiceSentence] = [
    VoiceSentence(
        text: "Breakfast at Denny's this morning, seventeen sixty",
        expenses: [
            ExpectedExpense(
                amount: Decimal(string: "17.60"),
                whats: ["breakfast"],
                places: ["Denny's"],
                categories: ["Food & Dining"],
                day: Day(2026, 12, 13)
            ),
        ]
    ),
    VoiceSentence(
        text: "Phone bill was eighty-five dollars on the 5th",
        expenses: [
            ExpectedExpense(
                amount: 85,
                whats: ["phone bill"],
                places: [""],
                categories: ["Bills & Utilities"],
                day: Day(2026, 12, 5)
            ),
        ]
    ),
    VoiceSentence(
        text: "$22.75 for a taxi on Monday",
        expenses: [
            ExpectedExpense(
                amount: Decimal(string: "22.75"),
                whats: ["taxi"],
                places: [""],
                categories: ["Transport"],
                day: Day(2026, 12, 7)
            ),
        ]
    ),
    VoiceSentence(
        text: "New shoes at Nike for a hundred and ten bucks last Friday",
        expenses: [
            ExpectedExpense(
                amount: 110,
                whats: ["shoes", "new shoes"],
                places: ["Nike"],
                categories: ["Shopping"],
                day: Day(2026, 12, 11)
            ),
        ]
    ),
    VoiceSentence(
        text: "Vegetables and milk at Safeway $34.60",
        expenses: [
            ExpectedExpense(
                amount: Decimal(string: "34.60"),
                whats: ["vegetables and milk"],
                places: ["Safeway"],
                categories: ["Groceries"],
                day: Day(2026, 12, 13)
            ),
        ]
    ),
    VoiceSentence(
        text: "Hotel in Boston on November 20 for $289",
        expenses: [
            ExpectedExpense(
                amount: 289,
                whats: ["hotel", "hotel in boston"],
                places: ["", "Boston"],
                categories: ["Travel"],
                day: Day(2026, 11, 20)
            ),
        ]
    ),
    VoiceSentence(
        text: "Twenty bucks for parking on the 20th",
        expenses: [
            ExpectedExpense(
                amount: 20,
                whats: ["parking"],
                places: [""],
                categories: ["Transport"],
                day: Day(2026, 11, 20)
            ),
        ]
    ),
    VoiceSentence(
        text: "Gym membership, forty-five dollars, two weeks ago",
        expenses: [
            ExpectedExpense(
                amount: 45,
                whats: ["gym membership"],
                places: [""],
                categories: ["Health", "Entertainment"],
                day: Day(2026, 11, 29)
            ),
        ]
    ),
    VoiceSentence(
        text: "Snacks at 7-Eleven",
        expenses: [
            ExpectedExpense(
                amount: nil,
                whats: ["snacks"],
                places: ["7-Eleven"],
                categories: ["Food & Dining", "Groceries"],
                day: Day(2026, 12, 13)
            ),
        ]
    ),
    VoiceSentence(
        text: "Got reimbursed $60 for dinner",
        expenses: [
            ExpectedExpense(
                amount: nil,
                whats: ["dinner"],
                places: [""],
                categories: ["Food & Dining"],
                day: Day(2026, 12, 13)
            ),
        ]
    ),
    VoiceSentence(
        text: "Spotify $11.99 on December 30",
        expenses: [
            ExpectedExpense(
                amount: Decimal(string: "11.99"),
                whats: ["spotify"],
                places: ["", "Spotify"],
                categories: ["Entertainment", "Bills & Utilities"],
                day: Day(2025, 12, 30)
            ),
        ]
    ),
    VoiceSentence(
        text: "Bus ticket three dollars and a sandwich nine fifty",
        expenses: [
            ExpectedExpense(
                amount: 3,
                whats: ["bus ticket"],
                places: [""],
                categories: ["Transport"],
                day: Day(2026, 12, 13)
            ),
            ExpectedExpense(
                amount: Decimal(string: "9.50"),
                whats: ["sandwich"],
                places: [""],
                categories: ["Food & Dining"],
                day: Day(2026, 12, 13)
            ),
        ]
    ),
]
