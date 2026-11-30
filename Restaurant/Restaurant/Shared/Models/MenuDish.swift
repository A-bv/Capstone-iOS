import Foundation

/// The dish the UI works with. It is independent of both the JSON the feed
/// sends (`MenuItem`) and the Core Data entity it is cached in (`Dish`), so a
/// change to either one can't ripple into the views.
struct MenuDish: Identifiable, Hashable, Codable {
	let id: String
	let title: String
	let price: String
	let description: String
	let imageURL: URL?
	let category: String

	/// The price as a number. The feed sends it as text ("10"), so a value it
	/// can't read counts as zero rather than breaking the order.
	var priceValue: Decimal {
		Decimal(string: price, locale: Locale(identifier: "en_US_POSIX")) ?? 0
	}

	/// The price in the user's currency format, such as "$10.00".
	var formattedPrice: String {
		Money.format(priceValue)
	}
}
