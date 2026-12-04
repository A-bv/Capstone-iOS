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

	@Test func dishesWithoutACourseComeLast() async {
		let viewModel = await loadedViewModel([item("Mystery", ""), item("Pasta", "mains")])
		#expect(viewModel.sections.map(\.id) == ["mains", "other"])
	}

	@Test func searchLeavesOnlyCoursesWithAMatch() async {
		let viewModel = await loadedViewModel([item("Bruschetta", "starters"), item("Pasta", "mains")])
		viewModel.searchText = "pas"
		#expect(viewModel.sections.map(\.id) == ["mains"])
	}

	// MARK: - Greeting

	@Test(arguments: [(9, MenuHero.Daypart.morning), (14, .afternoon), (20, .evening), (2, .evening)])
	func greetingFollowsTheTimeOfDay(hour: Int, expected: MenuHero.Daypart) {
		var calendar = Calendar(identifier: .gregorian)
		calendar.timeZone = TimeZone(identifier: "UTC")!
		let date = calendar.date(from: DateComponents(year: 2026, month: 11, day: 30, hour: hour))!

		#expect(MenuHero.Daypart(hour: hour) == expected)
		// The words follow the iPhone's language, so the test compares with
		// the part of the day's own words rather than with English.
		#expect(MenuHero.greeting(for: date, firstName: nil, calendar: calendar) == expected.salute)
		#expect(MenuHero.greeting(for: date, firstName: "Jane", calendar: calendar) == "\(expected.salute), Jane")
		#expect(MenuHero.greeting(for: date, firstName: "", calendar: calendar) == expected.salute)
	}

	// MARK: - Helpers

	private func loadedViewModel(_ items: [MenuItem]) async -> MenuViewModel {
		let cache = CoreDataMenuCache(context: PersistenceController(inMemory: true).container.viewContext)
		let viewModel = MenuViewModel(service: StubMenuService(items: items), cache: cache)
		await viewModel.loadMenu()
		return viewModel
	}

	private func item(_ title: String, _ category: String) -> MenuItem {
		MenuItem(title: title, image: "https://example.com/\(title).jpg", price: "10", category: category)
	}
}

private struct StubMenuService: MenuService {
	let items: [MenuItem]
	func fetchMenu() async throws -> [MenuItem] { items }
}
