import Foundation
import Observation

@MainActor
@Observable
final class MenuViewModel {
	/// The menu's load lifecycle as one value, so "loading" and "failed" can't
	/// both be true at once.
	enum LoadState: Equatable {
		case idle
		case loading
		case loaded
		case failed(String)
	}

	private(set) var state: LoadState = .idle
	private(set) var dishes: [MenuDish] = []
	var searchText: String = ""
	var selectedCategory: String?

	// Preferred display order; any categories the feed adds later are appended alphabetically.
	private let categoryOrder = ["starters", "mains", "desserts", "drinks", "sides", "specials"]

	private let service: MenuService
	private let cache: MenuCache
	private let transformer = MenuTransformer()
	private let houseDishes: [MenuDish]
	private var loadTask: Task<Void, Never>?
	/// Whether the menu was downloaded since the app opened.
	private var isUpToDate = false

	/// - Parameter houseDishes: Shown after the feed's dishes; the app passes
	///   `HouseMenu.dishes`, tests none, to count the feed's dishes alone.
	init(service: MenuService = MenuServiceImpl(), cache: MenuCache = CoreDataMenuCache(), houseDishes: [MenuDish] = []) {
		self.service = service
		self.cache = cache
		self.houseDishes = houseDishes
	}

	/// Categories present in the data, in the preferred order. Derived, so it
	/// can't fall out of sync with `dishes`.
	var categories: [String] {
		let present = Set(dishes.map(\.category).filter { !$0.isEmpty })
		return present.sorted { lhs, rhs in
			let li = categoryOrder.firstIndex(of: lhs) ?? Int.max
			let ri = categoryOrder.firstIndex(of: rhs) ?? Int.max
			return li == ri ? lhs < rhs : li < ri
		}
	}

	/// The dishes matching the current category and search text. Derived, so
	/// there is no cached copy to keep in sync.
	var filteredDishes: [MenuDish] {
		dishes.filter { dish in
			let matchesCategory = selectedCategory == nil || dish.category == selectedCategory
			return matchesCategory && matchesSearch(dish)
		}
	}

	/// What is searched for, without the space the keyboard adds after a word.
	var query: String { searchText.trimmingCharacters(in: .whitespacesAndNewlines) }

	private func matchesSearch(_ dish: MenuDish) -> Bool {
		query.isEmpty
			|| dish.title.range(of: query, options: [.caseInsensitive, .diacriticInsensitive], locale: .current) != nil
	}

	/// The feed answered, with no dish to show: not the same as still loading.
	var isMenuEmpty: Bool { state == .loaded && dishes.isEmpty }

	/// The matching dishes grouped by course, in menu order, the way a
	/// printed menu lists them. Dishes without a course come last.
	var sections: [MenuSection] {
		let matching = filteredDishes
		var result = categories.compactMap { category -> MenuSection? in
			let dishes = matching.filter { $0.category == category }
			return dishes.isEmpty ? nil : MenuSection(id: category, title: Self.title(forCategory: category), dishes: dishes)
		}
		let uncategorized = matching.filter { $0.category.isEmpty }
		if !uncategorized.isEmpty {
			result.append(MenuSection(id: "other", title: String(localized: "More dishes"), dishes: uncategorized))
		}
		return result
	}

	/// The course's name as the menu shows it, translated.
	static func title(forCategory category: String) -> String {
		switch category {
		case "starters": String(localized: "Starters")
		case "mains": String(localized: "Mains")
		case "desserts": String(localized: "Desserts")
		case "drinks": String(localized: "Drinks")
		case "sides": String(localized: "Sides")
		case "specials": String(localized: "Specials")
		default: category.capitalized
		}
	}

	/// Cancels an in-flight menu download, e.g. when the menu screen goes away.
	func cancelLoading() {
		loadTask?.cancel()
	}

	/// Selects a category, or clears the filter when the active one is tapped again.
	func toggleCategory(_ category: String) {
		selectedCategory = (selectedCategory == category) ? nil : category
	}

	/// Shows the saved menu at once, then downloads the current one.
	func getMenuData() {
		setDishes(cache.load())
		startLoadIfNeeded()
	}

	/// Downloads the menu once each time the app opens, so its dishes and
	/// prices follow the feed, and again while there is nothing to show. The
	/// loading check stops a rapid re-appear (e.g. a tab switch) from starting
	/// a second download.
	private func startLoadIfNeeded() {
		guard !isUpToDate || dishes.isEmpty, state != .loading else { return }
		state = .loading
		loadTask = Task { await loadMenu() }
	}

	/// Downloads, caches, and shows the menu, without the dishes whose price
	/// can't be read. When it fails or brings no dish, the saved menu stays.
	/// Separated so tests can await it directly with an injected service.
	func loadMenu() async {
		do {
			let items = try await service.fetchMenu()
			let downloaded = items.map(transformer.transform).filter(\.hasReadablePrice)
			if !downloaded.isEmpty { cache.save(downloaded) }
			setDishes(cache.load())
			isUpToDate = true
			state = .loaded
		} catch is CancellationError {
			state = .idle
		} catch let error as URLError where error.code == .cancelled {
			state = .idle
		} catch MenuServiceError.decoding {
			state = .failed(String(localized: "Couldn't read the menu data."))
		} catch is HTTPStatusError {
			state = .failed(String(localized: "The menu isn't available right now. Please try again later."))
		} catch {
			state = .failed(String(localized: "Couldn't load the menu. Please check your connection and try again."))
		}
	}

	/// Updates the dishes and drops a selected category that no longer exists.
	private func setDishes(_ newDishes: [MenuDish]) {
		dishes = HouseMenu.merged(into: newDishes, house: houseDishes)
		if let selected = selectedCategory, !categories.contains(selected) {
			selectedCategory = nil
		}
	}
}
