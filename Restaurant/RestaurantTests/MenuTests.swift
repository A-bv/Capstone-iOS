import Foundation
import Testing
@testable import Restaurant

@MainActor
struct MenuTests {
	// MARK: - Sections

	@Test func dishesAreGroupedByCourseInMenuOrder() async {
		let viewModel = await loadedViewModel([
			item("Lemon Dessert", "desserts"),
			item("Pasta", "mains"),
			item("Bruschetta", "starters"),
			item("Greek Salad", "starters"),
		])

		#expect(viewModel.sections.map(\.id) == ["starters", "mains", "desserts"])
		#expect(viewModel.sections.first?.dishes.count == 2)
	}

	@Test func houseDishesFollowTheFeedWithoutDuplicates() {
		let feed = [dish("Pasta", "mains")]
		let house = [dish("pasta", "mains"), dish("Baklava", "desserts")]

		let merged = HouseMenu.merged(into: feed, house: house)

		#expect(merged.map(\.id) == ["Pasta", "Baklava"])
		#expect(HouseMenu.merged(into: [], house: house).isEmpty, "A menu not loaded yet stays empty, so it still loads")
	}

	@Test func feedDishesWithBlankPhotosUseTheRestaurantsOwn() {
		let fish = DishFacts.corrected(dish("Grilled Fish", "mains"))
		#expect(fish.imageURL?.lastPathComponent == "dish-grilledFish.jpg")
	}

	/// The facts are keyed by the feed's titles, so a title the catalog
	/// doesn't know would lose its description and allergens without a word.
	@Test func everyDishOfTheRecordedFeedAndTheHouseHasFacts() throws {
		let fixture = URL(filePath: #filePath)
			.deletingLastPathComponent().deletingLastPathComponent()
			.appending(path: "RestaurantUITestHost/Fixtures/menu.json")
		let feed = try JSONSerialization.jsonObject(with: Data(contentsOf: fixture)) as? [String: Any]
		let titles = try #require(feed?["menu"] as? [[String: Any]]).compactMap { $0["title"] as? String }
		#expect(titles.count == 5)
		for title in titles + HouseMenu.dishes.map(\.id) {
			#expect(DishFacts.for(feedTitle: title) != nil, "\(title) has no facts")
		}
	}

	private func dish(_ title: String, _ category: String) -> MenuDish {
		MenuDish(id: title, title: title, price: "10", description: "", imageURL: nil, category: category)
	}

	@Test func dishesWithoutACourseComeLast() async {
		let viewModel = await loadedViewModel([item("Mystery", ""), item("Pasta", "mains")])
		#expect(viewModel.sections.map(\.id) == ["mains", "other"])
	}

	@Test func searchLeavesOnlyCoursesWithAMatch() async {
		let viewModel = await loadedViewModel([item("Bruschetta", "starters"), item("Pasta", "mains")])
		viewModel.searchText = "pas"
		#expect(viewModel.sections.map(\.id) == ["mains"])
	}

	@Test func searchIgnoresTheSpaceTheKeyboardAddsAfterAWord() async {
		let viewModel = await loadedViewModel([item("Bruschetta", "starters"), item("Pasta", "mains")])
		viewModel.searchText = "Pasta "
		#expect(viewModel.sections.map(\.id) == ["mains"])
		viewModel.searchText = " "
		#expect(viewModel.sections.count == 2)
	}

	// MARK: - Downloading

	@Test func aFeedWithoutDishesIsNotStillLoading() async {
		let viewModel = await loadedViewModel([])
		#expect(viewModel.isMenuEmpty)
	}

	@Test func aDishWhosePriceCannotBeReadIsLeftOut() async {
		let viewModel = await loadedViewModel([
			item("Pasta", "mains", price: "9.5"),
			item("Bruschetta", "starters", price: "ten"),
			item("Greek Salad", "starters", price: "12,50"),
			item("Grilled Fish", "mains", price: "-3"),
			item("Lemon Dessert", "desserts", price: ""),
		])
		#expect(viewModel.dishes.map(\.id) == ["Pasta"])
	}

	@Test func aServerErrorHasItsOwnMessage() async {
		let server = MenuViewModel(service: CountingMenuService(error: HTTPStatusError(status: 404)), cache: savedMenu([]))
		await server.loadMenu()
		#expect(server.state == .failed(String(localized: "The menu isn't available right now. Please try again later.")))
	}

	// MARK: - Server errors

	@Test(arguments: [404, 500])
	func anErrorPageIsNotAMenu(status: Int) async {
		let url = URL(string: "https://menu.test/\(UUID().uuidString).json")!
		StubURLProtocol.reply(to: url, status: status, data: Data("<html>Oops</html>".utf8))
		let configuration = URLSessionConfiguration.ephemeral
		configuration.protocolClasses = [StubURLProtocol.self]

		await #expect(throws: HTTPStatusError(status: status)) {
			try await URLSession(configuration: configuration).fetchData(from: url)
		}
	}

	@Test(arguments: [(500, 2), (503, 2), (429, 2), (404, 1)])
	func onlyAPassingServerErrorIsTriedAgain(status: Int, requests: Int) async {
		let session = FailingSession(error: HTTPStatusError(status: status))
		await #expect(throws: HTTPStatusError(status: status)) {
			try await MenuServiceImpl(session: session).fetchMenu()
		}
		#expect(await session.requestCount == requests)
	}

	// MARK: - Helpers

	private func savedMenu(_ dishes: [MenuDish]) -> MenuCache {
		let cache = CoreDataMenuCache(context: PersistenceController(inMemory: true).container.viewContext)
		cache.save(dishes)
		return cache
	}

	private func loadedViewModel(_ items: [MenuItem]) async -> MenuViewModel {
		let cache = CoreDataMenuCache(context: PersistenceController(inMemory: true).container.viewContext)
		let viewModel = MenuViewModel(service: StubMenuService(items: items), cache: cache)
		await viewModel.loadMenu()
		return viewModel
	}

	private func item(_ title: String, _ category: String, price: String = "10") -> MenuItem {
		MenuItem(title: title, image: "https://example.com/\(title).jpg", price: price, category: category)
	}
}

private struct StubMenuService: MenuService {
	let items: [MenuItem]
	func fetchMenu() async throws -> [MenuItem] { items }
}

@MainActor
private final class CountingMenuService: MenuService {
	private let result: Result<[MenuItem], any Error>
	private(set) var fetchCount = 0

	init(items: [MenuItem]) { result = .success(items) }
	init(error: any Error) { result = .failure(error) }

	func fetchMenu() async throws -> [MenuItem] {
		fetchCount += 1
		return try result.get()
	}
}

private actor FailingSession: DataSession {
	let error: any Error
	private(set) var requestCount = 0

	init(error: any Error) { self.error = error }

	func fetchData(from url: URL) async throws -> Data {
		requestCount += 1
		throw error
	}
}
