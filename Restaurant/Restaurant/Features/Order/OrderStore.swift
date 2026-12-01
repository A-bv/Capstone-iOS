import Foundation
import Observation

/// One dish in the order and how many of it.
struct OrderLine: Identifiable, Codable, Hashable {
	let dish: MenuDish
	var quantity: Int

	var id: MenuDish.ID { dish.id }
	var lineTotal: Decimal { dish.priceValue * Decimal(quantity) }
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

	func quantity(of dish: MenuDish) -> Int {
		lines.first { $0.id == dish.id }?.quantity ?? 0
	}

	func add(_ dish: MenuDish, quantity: Int = 1) {
		guard quantity > 0 else { return }
		if let index = lines.firstIndex(where: { $0.id == dish.id }) {
			lines[index].quantity += quantity
		} else {
			lines.append(OrderLine(dish: dish, quantity: quantity))
		}
	}

	/// Removes one; the dish leaves the order when its count reaches zero.
	func removeOne(_ dish: MenuDish) {
		guard let index = lines.firstIndex(where: { $0.id == dish.id }) else { return }
		if lines[index].quantity > 1 {
			lines[index].quantity -= 1
		} else {
			lines.remove(at: index)
		}
	}

	/// Adds every dish of a past order again, on top of what's already there.
	func reorder(_ lines: [OrderLine]) {
		lines.forEach { add($0.dish, quantity: $0.quantity) }
	}

	/// Empties the order once it's paid, keeping the customer's usual choices.
	func clear() {
		lines = []
		kitchenNote = ""
	}
}
