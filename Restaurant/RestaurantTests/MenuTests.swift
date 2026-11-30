import Foundation
import Testing
import UIKit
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

	// MARK: - Pairings

	@Test func pairingsComeFromTheOtherCourses() async {
		let viewModel = await loadedViewModel([
			item("Bruschetta", "starters"),
			item("Greek Salad", "starters"),
			item("Pasta", "mains"),
			item("Lemon Dessert", "desserts"),
		])
		let bruschetta = viewModel.dishes.first { $0.title == "Bruschetta" }!

		#expect(viewModel.pairings(for: bruschetta).map(\.title) == ["Pasta", "Lemon Dessert"])
	}

	// MARK: - Greeting

	@Test(arguments: [(9, "Buongiorno"), (14, "Buon pomeriggio"), (20, "Buonasera"), (2, "Buonasera")])
	func greetingFollowsTheTimeOfDay(hour: Int, expected: String) {
		var calendar = Calendar(identifier: .gregorian)
		calendar.timeZone = TimeZone(identifier: "UTC")!
		let date = calendar.date(from: DateComponents(year: 2026, month: 11, day: 30, hour: hour))!

		#expect(MenuHero.greeting(for: date, firstName: nil, calendar: calendar) == expected)
		#expect(MenuHero.greeting(for: date, firstName: "Jane", calendar: calendar) == "\(expected), Jane")
	}

	// MARK: - Photos

	@Test func aBlackPhotoCountsAsMissing() {
		#expect(ImagePipeline.isBlank(image(of: .black)))
		#expect(!ImagePipeline.isBlank(image(of: .systemYellow)))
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

	private func image(of color: UIColor) -> UIImage {
		UIGraphicsImageRenderer(size: CGSize(width: 40, height: 40)).image { context in
			color.setFill()
			context.fill(CGRect(x: 0, y: 0, width: 40, height: 40))
		}
	}
}

private struct StubMenuService: MenuService {
	let items: [MenuItem]
	func fetchMenu() async throws -> [MenuItem] { items }
}
