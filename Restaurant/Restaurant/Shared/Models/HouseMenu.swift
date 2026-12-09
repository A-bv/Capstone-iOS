import Foundation

/// Dishes the restaurant serves beyond the feed's five, with their own
/// photos. Shown after the feed's dishes of the same course. Example prices
/// for this demo.
enum HouseMenu {
	static let dishes: [MenuDish] = [
		dish("Hummus", price: "8", category: "starters"),
		dish("Falafel", price: "9", category: "starters"),
		dish("Lamb Souvlaki", price: "16", category: "mains"),
		dish("Mushroom Risotto", price: "15", category: "mains"),
		dish("Baklava", price: "7", category: "desserts"),
		dish("Panna Cotta", price: "7", category: "desserts"),
	]

	/// The feed's dishes, then the house dishes it doesn't already have. A
	/// menu that hasn't loaded yet stays empty, so it still loads.
	static func merged(into feed: [MenuDish], house: [MenuDish]) -> [MenuDish] {
		guard !feed.isEmpty else { return feed }
		let known = Set(feed.map { DishFacts.key($0.id) })
		return feed + house.filter { !known.contains(DishFacts.key($0.id)) }
	}

	private static func dish(_ title: String, price: String, category: String) -> MenuDish {
		DishFacts.corrected(MenuDish(id: title, title: title, price: price, description: "", imageURL: nil, category: category))
	}
}
