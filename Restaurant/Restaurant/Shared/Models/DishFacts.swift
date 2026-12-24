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
		case gluten, milk, eggs, fish, sesame, nuts

		var title: String {
			switch self {
			case .gluten: String(localized: "gluten")
			case .milk: String(localized: "milk")
			case .eggs: String(localized: "eggs")
			case .fish: String(localized: "fish")
			case .sesame: String(localized: "sesame")
			case .nuts: String(localized: "nuts")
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
	/// What's in the dish, in a sentence: the menu's wide cards and search.
	var description: String
	/// One line that makes you want the dish, on its page.
	var tagline: String
	/// Something interesting about the dish, on its page.
	var fact: String
	var ingredients: [String]
	var calories: Int
	var allergens: [Allergen]
	var tags: [Tag]
	/// The restaurant's own photo in the app, for a dish the feed has no
	/// usable photo of: the feed's fish and dessert photos are blank.
	var photo: String? = nil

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
			imageURL: facts.photo.flatMap { Bundle.main.url(forResource: $0, withExtension: "jpg") } ?? dish.imageURL,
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
				tagline: String(localized: "Summer in Athens, in a bowl: cold, crunchy and salty."),
				fact: String(localized: "Greeks call it horiatiki, the village salad. The feta goes on in one slab, never crumbled, so every bite gets its share."),
				ingredients: [String(localized: "romaine lettuce"), String(localized: "tomatoes"), String(localized: "cucumber"), String(localized: "green peppers"), String(localized: "red onion"), String(localized: "Kalamata olives"), String(localized: "feta"), String(localized: "oregano vinaigrette")],
				calories: 320,
				allergens: [.milk],
				tags: [.vegetarian, .glutenFree]
			),
			"bruschetta": DishFacts(
				description: String(localized: "Grilled sourdough rubbed with garlic, piled with diced tomatoes and basil, and finished with olive oil and sea salt."),
				tagline: String(localized: "Crunchy, garlicky toast under a heap of sweet tomatoes."),
				fact: String(localized: "The name comes from bruscare, Roman dialect for “to toast over coals”: it began as a way to taste the new season's olive oil."),
				ingredients: [String(localized: "sourdough bread"), String(localized: "tomatoes"), String(localized: "garlic"), String(localized: "basil"), String(localized: "olive oil"), String(localized: "sea salt")],
				calories: 260,
				allergens: [.gluten],
				tags: [.vegan]
			),
			"grilledfish": DishFacts(
				title: String(localized: "Grilled Fish"),
				description: String(localized: "The fish of the day, grilled over charcoal with lemon, capers and parsley, on a bed of dressed greens."),
				tagline: String(localized: "Smoky, flaky and bright with lemon, straight off the charcoal."),
				fact: String(localized: "Our fish is chosen each morning from the day's catch. That's why the menu only says “of the day”: it's whatever was best."),
				ingredients: [String(localized: "white fish fillet"), String(localized: "lemon"), String(localized: "capers"), String(localized: "parsley"), String(localized: "olive oil"), String(localized: "mixed greens")],
				calories: 410,
				allergens: [.fish],
				tags: [.glutenFree],
				photo: "dish-grilledFish"
			),
			"pasta": DishFacts(
				description: String(localized: "Penne with fried aubergine, cherry tomatoes, tomato sauce, fresh chilli, garlic and basil, finished with salted ricotta."),
				tagline: String(localized: "Silky aubergine, a kick of chilli and salty ricotta over hot penne."),
				fact: String(localized: "It's our take on pasta alla Norma, from Catania in Sicily, named in the 1800s after Bellini's opera Norma."),
				ingredients: [String(localized: "penne"), String(localized: "aubergine"), String(localized: "cherry tomatoes"), String(localized: "tomato sauce"), String(localized: "fresh chilli"), String(localized: "garlic"), String(localized: "basil"), String(localized: "salted ricotta")],
				calories: 620,
				allergens: [.gluten, .milk],
				tags: [.vegetarian, .spicy]
			),
			"lemondessert": DishFacts(
				title: String(localized: "Lemon Dessert"),
				description: String(localized: "Our grandmother's lemon ricotta cake: light, moist and bright with lemon zest, dusted with icing sugar."),
				tagline: String(localized: "Soft, moist and sunny: lemon cake the way Nonna makes it."),
				fact: String(localized: "The ricotta keeps it moist for days, a trick Italian bakers use instead of more butter."),
				ingredients: [String(localized: "ricotta"), String(localized: "lemon zest"), String(localized: "eggs"), String(localized: "flour"), String(localized: "sugar"), String(localized: "butter")],
				calories: 380,
				allergens: [.gluten, .eggs, .milk],
				tags: [.vegetarian],
				photo: "dish-lemonDessert"
			),
			"hummus": DishFacts(
				description: String(localized: "Chickpeas whipped with tahini, lemon and garlic, under a pool of olive oil and a pinch of chilli, with warm pita."),
				tagline: String(localized: "Velvety, nutty and lemony, made to be scooped up with warm pita."),
				fact: String(localized: "Hummus means chickpea in Arabic. The dish's full name, hummus bi tahina, simply means chickpeas with tahini."),
				ingredients: [String(localized: "chickpeas"), String(localized: "tahini"), String(localized: "lemon"), String(localized: "garlic"), String(localized: "olive oil"), String(localized: "pita")],
				calories: 340,
				allergens: [.gluten, .sesame],
				tags: [.vegan],
				photo: "dish-hummus"
			),
			"falafel": DishFacts(
				description: String(localized: "Crisp chickpea and herb fritters, green inside, with pickled turnips and a tahini dip."),
				tagline: String(localized: "Crackling outside, bright green and herby inside."),
				fact: String(localized: "The green comes from fresh parsley and coriander, ground raw with soaked chickpeas, never cooked ones."),
				ingredients: [String(localized: "chickpeas"), String(localized: "parsley"), String(localized: "coriander"), String(localized: "cumin"), String(localized: "pickled turnips"), String(localized: "tahini")],
				calories: 380,
				allergens: [.sesame],
				tags: [.vegan, .glutenFree],
				photo: "dish-falafel"
			),
			"lambsouvlaki": DishFacts(
				title: String(localized: "Lamb Souvlaki"),
				description: String(localized: "Three lamb skewers marinated in lemon, garlic and oregano, grilled over charcoal and served with fries and tomatoes."),
				tagline: String(localized: "Charred, juicy lamb skewers with crispy fries on the side."),
				fact: String(localized: "Souvlaki means little skewer, and Greek cooks were grilling meat on skewers more than three thousand years ago."),
				ingredients: [String(localized: "lamb"), String(localized: "lemon"), String(localized: "garlic"), String(localized: "oregano"), String(localized: "fries"), String(localized: "tomatoes")],
				calories: 720,
				allergens: [],
				tags: [.glutenFree],
				photo: "dish-lambSouvlaki"
			),
			"mushroomrisotto": DishFacts(
				title: String(localized: "Mushroom Risotto"),
				description: String(localized: "Creamy arborio rice with roasted mushrooms, white wine and parmesan, finished with parsley."),
				tagline: String(localized: "Creamy, earthy and rich with parmesan, stirred to order."),
				fact: String(localized: "A risotto is stirred for about 18 minutes: the rubbing frees the rice's starch, which makes it creamy without any cream."),
				ingredients: [String(localized: "arborio rice"), String(localized: "mushrooms"), String(localized: "white wine"), String(localized: "parmesan"), String(localized: "butter"), String(localized: "parsley")],
				calories: 590,
				allergens: [.milk],
				tags: [.vegetarian, .glutenFree],
				photo: "dish-mushroomRisotto"
			),
			"baklava": DishFacts(
				description: String(localized: "Layers of filo, butter and crushed pistachios, soaked in honey syrup. Two pieces."),
				tagline: String(localized: "Crisp, buttery layers held together with honey and pistachio."),
				fact: String(localized: "Good baklava has dozens of sheets of filo, each one brushed with butter by hand."),
				ingredients: [String(localized: "filo pastry"), String(localized: "pistachios"), String(localized: "butter"), String(localized: "honey"), String(localized: "sugar")],
				calories: 430,
				allergens: [.gluten, .nuts, .milk],
				tags: [.vegetarian],
				photo: "dish-baklava"
			),
			"pannacotta": DishFacts(
				title: String(localized: "Panna Cotta"),
				description: String(localized: "Vanilla cream set just firm enough to wobble, with fresh strawberries and their syrup."),
				tagline: String(localized: "Cool vanilla cream that trembles on the spoon, with ripe strawberries."),
				fact: String(localized: "Panna cotta means cooked cream. It comes from Piedmont, in the north of Italy."),
				ingredients: [String(localized: "cream"), String(localized: "vanilla"), String(localized: "sugar"), String(localized: "gelatine"), String(localized: "strawberries")],
				calories: 360,
				allergens: [.milk],
				tags: [.glutenFree],
				photo: "dish-pannaCotta"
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
