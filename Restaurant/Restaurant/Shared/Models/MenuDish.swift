import Foundation

/// The dish the UI works with. It is independent of both the JSON the feed
/// sends (`MenuItem`) and the Core Data entity it is cached in (`Dish`), so a
/// change to either one can't ripple into the views.
struct MenuDish: Identifiable, Equatable {
	let id: String
	let title: String
	let price: String
	let description: String
	let imageURL: URL?
	let category: String
}
