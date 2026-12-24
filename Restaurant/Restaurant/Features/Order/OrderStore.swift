import Foundation
import Observation

/// One dish in the order, with its sauces and extras, and how many of it.
/// The same dish with other extras is another line.
struct OrderLine: Identifiable, Codable, Hashable {
	let dish: MenuDish
	var quantity: Int
	var extras: [DishExtra]

	init(dish: MenuDish, quantity: Int, extras: [DishExtra] = []) {
		self.dish = dish
		self.quantity = quantity
		self.extras = extras.sorted { $0.id < $1.id }
	}

	/// Orders saved before extras existed have none.
	init(from decoder: Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		dish = try container.decode(MenuDish.self, forKey: .dish)
		quantity = try container.decode(Int.self, forKey: .quantity)
		extras = try container.decodeIfPresent([DishExtra].self, forKey: .extras) ?? []
	}

	var id: String {
		([dish.id] + extras.map(\.id)).joined(separator: "+")
	}

	/// The dish's price with its extras, for one.
	var unitPrice: Decimal { dish.priceValue + extras.reduce(0) { $0 + $1.price } }
	var lineTotal: Decimal { unitPrice * Decimal(quantity) }

	/// "Tzatziki and side salad", or nil without extras.
	var extrasSummary: String? {
		extras.isEmpty ? nil : extras.map(\.name).formatted(.list(type: .and))
	}
}

/// How the customer pays. Payment in this demo is simulated: no money moves.
enum PaymentMethod: String, Codable, CaseIterable, Identifiable {
	case applePay
	case card

	var id: Self { self }
}

/// The order being put together, shared by the menu cards, the dish screen,
/// the order pill and the cart, so a dish added anywhere shows up everywhere.
@MainActor
@Observable
final class OrderStore {
	private(set) var lines: [OrderLine] = []

	var fulfillment: Fulfillment = .delivery
	var tip: TipChoice = .fifteen
	var paymentMethod: PaymentMethod = .applePay
	var kitchenNote = ""

	var isEmpty: Bool { lines.isEmpty }
	var itemCount: Int { lines.reduce(0) { $0 + $1.quantity } }
	var subtotal: Decimal { lines.reduce(0) { $0 + $1.lineTotal } }
	var pricing: OrderPricing { OrderPricing(subtotal: subtotal, fulfillment: fulfillment, tip: tip) }

	/// The lines as the cart lists them, each with an id that stays the same
	/// when its extras change: ticking one updates the row in place, and
	/// VoiceOver stays on it.
	var rows: [(id: String, line: OrderLine)] {
		var seen: [MenuDish.ID: Int] = [:]
		return lines.map { line in
			let rank = seen[line.dish.id, default: 0]
			seen[line.dish.id] = rank + 1
			return (id: "\(line.dish.id)#\(rank)", line: line)
		}
	}

	/// How many of a dish are in the order, whatever their extras.
	func quantity(of dish: MenuDish) -> Int {
		lines.filter { $0.dish.id == dish.id }.reduce(0) { $0 + $1.quantity }
	}

	func add(_ dish: MenuDish, quantity: Int = 1, extras: [DishExtra] = []) {
		guard quantity > 0 else { return }
		let line = OrderLine(dish: dish, quantity: quantity, extras: extras)
		if let index = lines.firstIndex(where: { $0.id == line.id }) {
			lines[index].quantity += quantity
		} else {
			lines.append(line)
		}
	}

	/// Changes how many of a line are in the cart, with the same extras; the
	/// line goes at zero.
	func setQuantity(_ quantity: Int, of lineID: OrderLine.ID) {
		guard let index = lines.firstIndex(where: { $0.id == lineID }) else { return }
		if quantity > 0 {
			lines[index].quantity = quantity
		} else {
			lines.remove(at: index)
		}
	}

	/// Adds or removes a sauce or an extra on a line, for every one of that
	/// dish in it. A line that then matches another, with the same extras,
	/// joins it.
	func toggleExtra(_ extra: DishExtra, in lineID: OrderLine.ID) {
		guard let index = lines.firstIndex(where: { $0.id == lineID }) else { return }
		let line = lines[index]
		var extras = line.extras
		if let existing = extras.firstIndex(where: { $0.id == extra.id }) {
			extras.remove(at: existing)
		} else {
			extras.append(extra)
		}
		let updated = OrderLine(dish: line.dish, quantity: line.quantity, extras: extras)
		if let other = lines.firstIndex(where: { $0.id == updated.id }), other != index {
			lines[other].quantity += line.quantity
			lines.remove(at: index)
		} else {
			lines[index] = updated
		}
	}

	/// Adds the dishes of a past order again, on top of what's already there,
	/// as the menu has them now: the price may have changed. A dish the menu
	/// no longer has is left out. With no menu to compare with, the dishes
	/// are added as they were saved, with the restaurant's own photos looked
	/// up again: an update of the app moves them.
	/// - Returns: The names of the dishes left out.
	@discardableResult
	func reorder(_ lines: [OrderLine], from menu: [MenuDish] = []) -> [String] {
		let current = Dictionary(menu.map { (DishFacts.key($0.id), $0) }, uniquingKeysWith: { first, _ in first })
		var leftOut: [String] = []
		for line in lines {
			if let dish = menu.isEmpty ? DishFacts.corrected(line.dish) : current[DishFacts.key(line.dish.id)] {
				add(dish, quantity: line.quantity, extras: line.extras)
			} else if !leftOut.contains(line.dish.title) {
				leftOut.append(line.dish.title)
			}
		}
		return leftOut
	}

	/// Takes out what was just paid for, and its note. A dish added or a note
	/// changed while the payment went through stays for the next order.
	func remove(paid: [OrderLine], note: String) {
		for line in paid {
			guard let index = lines.firstIndex(where: { $0.id == line.id }) else { continue }
			lines[index].quantity -= line.quantity
			if lines[index].quantity <= 0 { lines.remove(at: index) }
		}
		if kitchenNote == note { kitchenNote = "" }
	}

	/// Back to a new order, when the person logs out.
	func clear() {
		lines = []
		kitchenNote = ""
		fulfillment = .delivery
		tip = .fifteen
		paymentMethod = .applePay
	}
}
