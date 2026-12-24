import Foundation
import Testing
@testable import Restaurant

/// The feed on its way to the menu: decoded, turned into dishes and asked
/// for again after a passing failure.
@MainActor
struct MenuServiceTests {
	// MARK: - Decoding

	@Test func theDescriptionIsReadFromTheFeedsKey() throws {
		let menu = try decode(#"{ "menu": [ { "title": "Bruschetta", "image": "https://x/i.jpg", "price": "10", "description": "Grilled bread." } ] }"#)
		#expect(menu.first?.itemDescription == "Grilled bread.")
	}

	@Test func aDishCanHaveNoDescription() throws {
		let menu = try decode(#"{ "menu": [ { "title": "A", "image": "i", "price": "1" } ] }"#)
		#expect(menu.count == 1)
		#expect(menu.first?.itemDescription == nil)
	}

	@Test(arguments: [(#""10""#, "10"), ("9", "9"), ("9.5", "9.5")])
	func thePriceIsReadAsTextOrAsANumber(json: String, price: String) throws {
		let menu = try decode(#"{ "menu": [ { "title": "A", "image": "i", "price": \#(json) } ] }"#)
		#expect(menu.first?.price == price)
	}

	private func decode(_ json: String) throws -> [MenuItem] {
		try JSONDecoder().decode(MenuList.self, from: Data(json.utf8)).menu
	}

	// MARK: - Transformer

	/// A dish the facts catalog doesn't know keeps the feed's text.
	@Test func anItemOfTheFeedBecomesADish() {
		let item = MenuItem(title: "Focaccia", image: "https://x/b.jpg", price: "10", itemDescription: "Tomatoes.", category: "starters")
		let dish = MenuTransformer().transform(item)
		#expect(dish.id == "Focaccia")
		#expect(dish.title == "Focaccia")
		#expect(dish.price == "10")
		#expect(dish.description == "Tomatoes.")
		#expect(dish.imageURL == URL(string: "https://x/b.jpg"))
		#expect(dish.category == "starters")
	}

	@Test func whatTheFeedLeavesOutIsEmpty() {
		let dish = MenuTransformer().transform(MenuItem(title: "A", image: "i", price: "1"))
		#expect(dish.description == "")
		#expect(dish.category == "")
	}

	// MARK: - Service

	@Test func aPassingFailureIsTriedOnceMore() async throws {
		let json = Data(#"{ "menu": [ { "title": "Bruschetta", "image": "i", "price": "10", "category": "starters" } ] }"#.utf8)
		let session = ScriptedSession([.failure(URLError(.timedOut)), .success(json)])
		let items = try await MenuServiceImpl(session: session).fetchMenu()

		#expect(await session.requestCount == 2)
		#expect(items.first?.title == "Bruschetta")
	}

	@Test func anAnswerThatIsNotAMenuIsADecodingError() async {
		let session = ScriptedSession([.success(Data("not json".utf8))])
		await #expect(throws: MenuServiceError.self) {
			try await MenuServiceImpl(session: session).fetchMenu()
		}
	}
}

/// Gives its answers in order, then the last one again.
private actor ScriptedSession: DataSession {
	private let answers: [Result<Data, any Error>]
	private(set) var requestCount = 0

	init(_ answers: [Result<Data, any Error>]) { self.answers = answers }

	func fetchData(from url: URL) async throws -> Data {
		requestCount += 1
		return try answers[min(requestCount, answers.count) - 1].get()
	}
}
