import Foundation

/// Turns a decoded feed item into the domain model the app uses, so the JSON
/// shape stays confined to the networking layer.
struct MenuTransformer {
	func transform(_ item: MenuItem) -> MenuDish {
		MenuDish(
			id: item.title,
			title: item.title,
			price: item.price,
			description: item.itemDescription ?? "",
			imageURL: URL(string: item.image),
			category: item.category ?? ""
		)
	}
}
