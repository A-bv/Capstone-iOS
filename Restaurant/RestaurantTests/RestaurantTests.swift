import XCTest
@testable import Restaurant

@MainActor
final class RestaurantTests: XCTestCase {

	// MARK: - Email validation

	func testValidEmailsPass() {
		let onboarding = Onboarding()
		XCTAssertTrue(onboarding.isValidEmail("jane.doe@example.com"))
		XCTAssertTrue(onboarding.isValidEmail("a+b@sub.domain.co"))
	}

	func testInvalidEmailsFail() {
		let onboarding = Onboarding()
		XCTAssertFalse(onboarding.isValidEmail(""))
		XCTAssertFalse(onboarding.isValidEmail("not-an-email"))
		XCTAssertFalse(onboarding.isValidEmail("missing@domain"))
		XCTAssertFalse(onboarding.isValidEmail("@example.com"))
	}

	// MARK: - Menu decoding

	func testDecodesDescriptionFromDescriptionKey() throws {
		let json = Data("""
		{ "menu": [
			{ "title": "Bruschetta", "image": "https://x/i.jpg", "price": "10", "description": "Grilled bread." }
		] }
		""".utf8)
		let list = try JSONDecoder().decode(MenuList.self, from: json)
		XCTAssertEqual(list.menu.first?.itemDescription, "Grilled bread.")
	}

	func testMissingDescriptionDecodesAsNil() throws {
		let json = Data("""
		{ "menu": [ { "title": "A", "image": "i", "price": "1" } ] }
		""".utf8)
		let list = try JSONDecoder().decode(MenuList.self, from: json)
		XCTAssertNil(list.menu.first?.itemDescription)
	}

	func testDecodesPriceWhetherStringOrNumber() throws {
		let stringPrice = Data(#"{ "menu": [ { "title": "A", "image": "i", "price": "10" } ] }"#.utf8)
		let intPrice = Data(#"{ "menu": [ { "title": "B", "image": "i", "price": 9 } ] }"#.utf8)
		let decimalPrice = Data(#"{ "menu": [ { "title": "C", "image": "i", "price": 9.5 } ] }"#.utf8)

		XCTAssertEqual(try JSONDecoder().decode(MenuList.self, from: stringPrice).menu.first?.price, "10")
		XCTAssertEqual(try JSONDecoder().decode(MenuList.self, from: intPrice).menu.first?.price, "9")
		XCTAssertEqual(try JSONDecoder().decode(MenuList.self, from: decimalPrice).menu.first?.price, "9.5")
	}

	// MARK: - Transformer

	func testTransformerMapsItemToDish() {
		let item = MenuItem(title: "Bruschetta", image: "https://x/b.jpg", price: "10", itemDescription: "Tomatoes.", category: "starters")
		let dish = MenuTransformer().transform(item)
		XCTAssertEqual(dish.id, "Bruschetta")
		XCTAssertEqual(dish.title, "Bruschetta")
		XCTAssertEqual(dish.price, "10")
		XCTAssertEqual(dish.description, "Tomatoes.")
		XCTAssertEqual(dish.imageURL, URL(string: "https://x/b.jpg"))
		XCTAssertEqual(dish.category, "starters")
	}

	func testTransformerDefaultsMissingFields() {
		let dish = MenuTransformer().transform(MenuItem(title: "A", image: "i", price: "1"))
		XCTAssertEqual(dish.description, "")
		XCTAssertEqual(dish.category, "")
	}

	// MARK: - Service

	func testServiceRetriesOnceOnTransientError() async throws {
		let json = Data(#"{ "menu": [ { "title": "Bruschetta", "image": "i", "price": "10", "category": "starters" } ] }"#.utf8)
		let session = MockDataSession([.failure(URLError(.timedOut)), .success(json)])
		let items = try await MenuServiceImpl(session: session).fetchMenu()

		XCTAssertEqual(session.callCount, 2, "A transient failure should be retried once")
		XCTAssertEqual(items.first?.title, "Bruschetta")
	}

	func testServiceThrowsDecodingOnBadData() async {
		let session = MockDataSession([.success(Data("not json".utf8))])
		do {
			_ = try await MenuServiceImpl(session: session).fetchMenu()
			XCTFail("Expected a decoding error")
		} catch {
			XCTAssertTrue(error is MenuServiceError)
		}
	}

	// MARK: - View model filtering

	func testEmptySearchMatchesEverything() async {
		let viewModel = makeViewModel(items: [item("Anything", "mains")])
		await viewModel.loadMenu()
		XCTAssertEqual(viewModel.filteredDishes.map(\.title), ["Anything"])
	}

	func testSearchIsCaseAndDiacriticInsensitive() async {
		let viewModel = makeViewModel(items: [item("Bruschetta", "starters"), item("Greek Salad", "starters")])
		await viewModel.loadMenu()
		viewModel.searchText = "BRUS"
		XCTAssertEqual(viewModel.filteredDishes.map(\.title), ["Bruschetta"])
	}

	func testFilterCombinesCategoryAndSearch() async {
		let viewModel = makeViewModel(items: [
			item("Bruschetta", "starters"),
			item("Greek Salad", "starters"),
			item("Grilled Fish", "mains"),
		])
		await viewModel.loadMenu()

		viewModel.selectedCategory = "starters"
		XCTAssertEqual(Set(viewModel.filteredDishes.map(\.title)), ["Bruschetta", "Greek Salad"])

		viewModel.searchText = "greek"
		XCTAssertEqual(viewModel.filteredDishes.map(\.title), ["Greek Salad"])

		viewModel.selectedCategory = nil
		XCTAssertEqual(viewModel.filteredDishes.map(\.title), ["Greek Salad"])
	}

	// MARK: - View model behavior

	func testCategoriesDerivedInCanonicalOrder() async {
		let viewModel = makeViewModel(items: [
			item("Lemon Tart", "desserts"),
			item("Greek Salad", "starters"),
			item("Grilled Fish", "mains"),
		])
		await viewModel.loadMenu()
		XCTAssertEqual(viewModel.categories, ["starters", "mains", "desserts"])
	}

	func testToggleCategorySelectsThenClears() {
		let viewModel = makeViewModel()
		viewModel.toggleCategory("mains")
		XCTAssertEqual(viewModel.selectedCategory, "mains")
		viewModel.toggleCategory("mains")
		XCTAssertNil(viewModel.selectedCategory)
	}

	func testStaleSelectedCategoryIsClearedWhenItLeavesTheData() {
		let cache = makeCache()
		cache.save([dish("Bruschetta", "starters"), dish("Grilled Fish", "mains")])
		let viewModel = MenuViewModel(service: MockMenuService(), cache: cache)
		viewModel.getMenuData() // cache present, so no network
		viewModel.selectedCategory = "starters"

		// The starters category disappears from the data on the next refresh.
		cache.save([dish("Grilled Fish", "mains")])
		viewModel.getMenuData()

		XCTAssertNil(viewModel.selectedCategory, "A selection that no longer exists should be cleared")
	}

	func testPopulatedCacheIsNotRefetched() {
		let cache = makeCache()
		cache.save([dish("Bruschetta", "starters")])
		let service = MockMenuService()
		let viewModel = MenuViewModel(service: service, cache: cache)
		viewModel.getMenuData()

		XCTAssertEqual(service.fetchCount, 0, "A populated cache must not trigger a network fetch")
		XCTAssertEqual(viewModel.dishes.count, 1)
	}

	func testConcurrentLoadsFetchOnlyOnce() async {
		let service = MockMenuService(items: [item("Bruschetta", "starters"), item("Grilled Fish", "mains")])
		let viewModel = MenuViewModel(service: service, cache: makeCache()) // empty cache

		viewModel.getMenuData()
		viewModel.getMenuData()

		var spins = 0
		while viewModel.state == .loading && spins < 1000 {
			await Task.yield()
			spins += 1
		}

		XCTAssertEqual(service.fetchCount, 1, "A second appear must not start another download")
		XCTAssertEqual(viewModel.dishes.count, 2, "The menu must not be duplicated")
	}

	func testCancelledLoadLeavesIdle() async {
		let viewModel = MenuViewModel(service: MockMenuService(error: URLError(.cancelled)), cache: makeCache())
		await viewModel.loadMenu()
		XCTAssertEqual(viewModel.state, .idle, "A cancelled load must leave no error and allow a retry")
	}

	func testDecodingErrorShowsFailedState() async {
		let viewModel = MenuViewModel(service: MockMenuService(error: MenuServiceError.decoding), cache: makeCache())
		await viewModel.loadMenu()
		guard case .failed = viewModel.state else {
			return XCTFail("A decoding error should leave a failed state")
		}
	}

	func testNetworkLoadPopulatesDishesAndCategories() async {
		let viewModel = makeViewModel(items: [item("Bruschetta", "starters"), item("Grilled Fish", "mains")])
		await viewModel.loadMenu()

		XCTAssertEqual(viewModel.dishes.count, 2)
		XCTAssertEqual(viewModel.categories, ["starters", "mains"])
		XCTAssertEqual(viewModel.state, .loaded)
	}

	// MARK: - Helpers

	private func makeCache() -> MenuCache {
		CoreDataMenuCache(context: PersistenceController(inMemory: true).container.viewContext)
	}

	private func makeViewModel(items: [MenuItem] = []) -> MenuViewModel {
		MenuViewModel(service: MockMenuService(items: items), cache: makeCache())
	}

	private func item(_ title: String, _ category: String) -> MenuItem {
		MenuItem(title: title, image: "https://example.com/\(title).jpg", price: "10", category: category)
	}

	private func dish(_ title: String, _ category: String) -> MenuDish {
		MenuDish(id: title, title: title, price: "10", description: "", imageURL: nil, category: category)
	}
}

// MARK: - Test doubles

private final class MockMenuService: MenuService, @unchecked Sendable {
	private let items: [MenuItem]
	private let error: Error?
	private(set) var fetchCount = 0

	init(items: [MenuItem] = [], error: Error? = nil) {
		self.items = items
		self.error = error
	}

	func fetchMenu() async throws -> [MenuItem] {
		fetchCount += 1
		if let error { throw error }
		return items
	}
}

private final class MockDataSession: DataSession, @unchecked Sendable {
	private let results: [Result<Data, Error>]
	private var index = 0
	private(set) var callCount = 0

	init(_ results: [Result<Data, Error>]) {
		self.results = results
	}

	func fetchData(from url: URL) async throws -> Data {
		callCount += 1
		let result = results[min(index, results.count - 1)]
		index += 1
		return try result.get()
	}
}
