import Foundation

/// What the menu feed doesn't say about a dish: a proper description, the
/// ingredients, calories, allergens and diet. The feed only sends a title, a
/// price, one line of text and a photo, and two of its entries are wrong (a
/// misspelt dessert, a fish described as a bruschetta), so the restaurant's
/// own copy lives here, keyed by the feed's title.
///
/// Calories and allergens are example values for this demo; the dish screen
/// says so.
struct DishFacts: Equatable {
	enum Allergen: String, CaseIterable {
		case gluten, milk, eggs, fish

		var title: String {
			switch self {
			case .gluten: String(localized: "gluten")
			case .milk: String(localized: "milk")
			case .eggs: String(localized: "eggs")
			case .fish: String(localized: "fish")
			}
		}
	}

	enum Tag: String, CaseIterable, Identifiable {
		case vegetarian, vegan, glutenFree, spicy

		var id: Self { self }

		var title: String {
			switch self {
			case .vegetarian: String(localized: "Vegetarian")
			case .vegan: String(localized: "Vegan")
			case .glutenFree: String(localized: "Gluten-free")
			case .spicy: String(localized: "Spicy")
			}
		}

		var systemImage: String {
			switch self {
			case .vegetarian, .vegan: "leaf.fill"
			case .glutenFree: "checkmark.seal.fill"
			case .spicy: "flame.fill"
			}
		}
	}

	/// The dish's name, when the feed misspells it or it has a French name.
	var title: String?
	var description: String
	var ingredients: [String]
	var calories: Int
	var allergens: [Allergen]
	var tags: [Tag]

	/// The facts for a dish of the feed, or nil for a dish this catalog
	/// doesn't know, which then shows only what the feed sends.
	static func `for`(feedTitle: String) -> DishFacts? {
		catalog[key(feedTitle)]
	}

	/// The dish with the restaurant's own name and description where this
	/// catalog has them. Applied to the feed and to the cache, so a menu
	/// cached before a correction shows it too. The id is left as it is.
	static func corrected(_ dish: MenuDish) -> MenuDish {
		guard let facts = self.for(feedTitle: dish.id) else { return dish }
		return MenuDish(
			id: dish.id,
			title: facts.title ?? dish.title,
			price: dish.price,
			description: facts.description,
			imageURL: dish.imageURL,
			category: dish.category
		)
	}

	/// Lowercase letters only, so "Lemon Desert" and "Lemon Dessert" match.
	static func key(_ title: String) -> String {
		String(title.lowercased().filter(\.isLetter))
			.replacingOccurrences(of: "desert", with: "dessert")
	}

	/// Built once: a lookup runs for every dish of the feed and several
	/// times per redraw of a dish's page.
	private static let catalog: [String: DishFacts] = {
		[
			"greeksalad": DishFacts(
				title: String(localized: "Greek Salad"),
				description: String(localized: "Crisp romaine, tomatoes, cucumber, green peppers, red onion and Kalamata olives, under a slab of feta and our oregano vinaigrette."),
				ingredients: [String(localized: "romaine lettuce"), String(localized: "tomatoes"), String(localized: "cucumber"), String(localized: "green peppers"), String(localized: "red onion"), String(localized: "Kalamata olives"), String(localized: "feta"), String(localized: "oregano vinaigrette")],
				calories: 320,
				allergens: [.milk],
				tags: [.vegetarian, .glutenFree]
			),
			"bruschetta": DishFacts(
				description: String(localized: "Grilled sourdough rubbed with garlic, piled with diced tomatoes and basil, and finished with olive oil and sea salt."),
				ingredients: [String(localized: "sourdough bread"), String(localized: "tomatoes"), String(localized: "garlic"), String(localized: "basil"), String(localized: "olive oil"), String(localized: "sea salt")],
				calories: 260,
				allergens: [.gluten],
				tags: [.vegan]
			),
			"grilledfish": DishFacts(
				title: String(localized: "Grilled Fish"),
				description: String(localized: "The fish of the day, grilled over charcoal with lemon, capers and parsley, on a bed of dressed greens."),
				ingredients: [String(localized: "white fish fillet"), String(localized: "lemon"), String(localized: "capers"), String(localized: "parsley"), String(localized: "olive oil"), String(localized: "mixed greens")],
				calories: 410,
				allergens: [.fish],
				tags: [.glutenFree]
			),
			"pasta": DishFacts(
				description: String(localized: "Penne with fried aubergine, cherry tomatoes, tomato sauce, fresh chilli, garlic and basil, finished with salted ricotta."),
				ingredients: [String(localized: "penne"), String(localized: "aubergine"), String(localized: "cherry tomatoes"), String(localized: "tomato sauce"), String(localized: "fresh chilli"), String(localized: "garlic"), String(localized: "basil"), String(localized: "salted ricotta")],
				calories: 620,
				allergens: [.gluten, .milk],
				tags: [.vegetarian, .spicy]
			),
			"lemondessert": DishFacts(
				title: String(localized: "Lemon Dessert"),
				description: String(localized: "Our grandmother's lemon ricotta cake: light, moist and bright with lemon zest, dusted with icing sugar."),
				ingredients: [String(localized: "ricotta"), String(localized: "lemon zest"), String(localized: "eggs"), String(localized: "flour"), String(localized: "sugar"), String(localized: "butter")],
				calories: 380,
				allergens: [.gluten, .eggs, .milk],
				tags: [.vegetarian]
			),
		]
	}()
}

/// A sauce or an extra added to a dish, with what it adds to the price.
/// Example prices for this demo.
struct DishExtra: Identifiable, Codable, Hashable {
	enum Kind: String, Codable {
		case sauce
		case extra
	}

	let id: String
	/// Kept in the language it was ordered in, so a past receipt doesn't change.
	let name: String
	let price: Decimal
	let kind: Kind

	/// The sauces and extras offered with a course.
	static func options(forCategory category: String) -> [DishExtra] {
		switch category {
		case "starters":
			[
				DishExtra(id: "aioli", name: String(localized: "Garlic aioli"), price: 1, kind: .sauce),
				DishExtra(id: "tzatziki", name: String(localized: "Tzatziki"), price: 1, kind: .sauce),
				DishExtra(id: "feta", name: String(localized: "Extra feta"), price: Decimal(string: "1.50")!, kind: .extra),
				DishExtra(id: "pita", name: String(localized: "Toasted pita"), price: 2, kind: .extra),
			]
		case "mains":
			[
				DishExtra(id: "lemonHerb", name: String(localized: "Lemon and herb sauce"), price: 1, kind: .sauce),
				DishExtra(id: "tzatziki", name: String(localized: "Tzatziki"), price: 1, kind: .sauce),
				DishExtra(id: "chilli", name: String(localized: "Extra chilli"), price: 0, kind: .extra),
				DishExtra(id: "sideSalad", name: String(localized: "Side salad"), price: 3, kind: .extra),
			]
		case "desserts":
			[
				DishExtra(id: "honey", name: String(localized: "Honey drizzle"), price: Decimal(string: "0.50")!, kind: .sauce),
				DishExtra(id: "cream", name: String(localized: "Whipped cream"), price: 1, kind: .extra),
				DishExtra(id: "sorbet", name: String(localized: "Scoop of lemon sorbet"), price: Decimal(string: "2.50")!, kind: .extra),
			]
		default:
			[]
		}
	}
}
