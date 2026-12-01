import Foundation

/// Turns a decoded feed item into the domain model the app uses, so the JSON
/// shape stays confined to the networking layer.
struct MenuTransformer {
	/// The restaurant's own name and description replace the feed's where it
	/// has them; the id stays the feed's title so saved orders still match.
	func transform(_ item: MenuItem) -> MenuDish {
		DishFacts.corrected(MenuDish(
			id: item.title,
			title: item.title,
			price: item.price,
			description: item.itemDescription ?? "",
			imageURL: URL(string: item.image),
			category: item.category ?? ""
		))
	}
}
