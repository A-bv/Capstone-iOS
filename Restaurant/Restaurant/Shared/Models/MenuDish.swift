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

	/// The price as a number. The feed sends it as text ("10"); a dish whose
	/// price can't be read is left out of the menu, so it's never sold as free.
	var priceValue: Decimal { readablePrice ?? 0 }

	var hasReadablePrice: Bool { readablePrice != nil }

	/// Digits, with or without cents. `Decimal` alone would read the "12" of
	/// "12,50" and drop the rest.
	private var readablePrice: Decimal? {
		guard price.range(of: #"^\d+(\.\d+)?$"#, options: .regularExpression) != nil else { return nil }
		return Decimal(string: price, locale: Locale(identifier: "en_US_POSIX"))
	}

	/// The price in the user's currency format, such as "$10.00".
	var formattedPrice: String {
		Money.format(priceValue)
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
}
