import Foundation

/// How the order reaches the customer.
enum Fulfillment: String, Codable, CaseIterable, Identifiable {
	case delivery
	case pickup

	var id: Self { self }
}

/// The courier tip, as a share of the subtotal.
enum TipChoice: String, Codable, CaseIterable, Identifiable {
	case none
	case ten
	case fifteen
	case twenty

	var id: Self { self }

	var rate: Decimal {
		switch self {
		case .none: 0
		case .ten: Decimal(string: "0.10")!
		case .fifteen: Decimal(string: "0.15")!
		case .twenty: Decimal(string: "0.20")!
		}
	}
}

/// The lines of a receipt. A pure value computed from the subtotal and the
/// checkout choices, so every total in the app is tested in one place.
struct OrderPricing: Codable, Equatable {
	/// Example values for this demo; a real restaurant sets its own.
	enum Policy {
		static let deliveryFee = Decimal(string: "2.99")!
		static let taxRate = Decimal(string: "0.10")!
	}

	let subtotal: Decimal
	let deliveryFee: Decimal
	let taxes: Decimal
	let tip: Decimal

	var total: Decimal { subtotal + deliveryFee + taxes + tip }

	init(subtotal: Decimal, fulfillment: Fulfillment, tip: TipChoice) {
		let hasItems = subtotal > 0
		let isDelivery = fulfillment == .delivery
		self.subtotal = subtotal
		self.deliveryFee = isDelivery && hasItems ? Policy.deliveryFee : 0
		self.taxes = Money.rounded(subtotal * Policy.taxRate)
		// There is no courier to tip when the customer picks the order up.
		self.tip = isDelivery ? Money.rounded(subtotal * tip.rate) : 0
	}

	/// What a tip choice would add, for the amounts under the tip chips.
	static func tipAmount(_ choice: TipChoice, on subtotal: Decimal) -> Decimal {
		Money.rounded(subtotal * choice.rate)
	}
}
