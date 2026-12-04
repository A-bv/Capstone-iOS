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
