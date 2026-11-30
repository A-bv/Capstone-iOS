import Foundation
import Testing
@testable import Restaurant

@MainActor
struct OrderTests {
	private let bruschetta = MenuDish(id: "Bruschetta", title: "Bruschetta", price: "10", description: "", imageURL: nil, category: "starters")
	private let pasta = MenuDish(id: "Pasta", title: "Pasta", price: "12.50", description: "", imageURL: nil, category: "mains")

	// MARK: - Store

	@Test func addingTheSameDishTwiceRaisesItsCount() {
		let order = OrderStore()
		order.add(bruschetta)
		order.add(bruschetta, quantity: 2)

		#expect(order.lines.count == 1)
		#expect(order.quantity(of: bruschetta) == 3)
		#expect(order.itemCount == 3)
	}

	@Test func removingTheLastOneTakesTheDishOut() {
		let order = OrderStore()
		order.add(bruschetta)
		order.removeOne(bruschetta)

		#expect(order.isEmpty)
		#expect(order.quantity(of: bruschetta) == 0)
	}

	@Test func subtotalAddsEveryLine() {
		let order = OrderStore()
		order.add(bruschetta, quantity: 2)
		order.add(pasta)

		#expect(order.subtotal == Decimal(string: "32.50"))
	}

	@Test func clearEmptiesTheOrderButKeepsTheChoices() {
		let order = OrderStore()
		order.add(pasta)
		order.fulfillment = .pickup
		order.kitchenNote = "No basil"
		order.clear()

		#expect(order.isEmpty)
		#expect(order.kitchenNote.isEmpty)
		#expect(order.fulfillment == .pickup)
	}

	@Test func unreadablePriceCountsAsZero() {
		let odd = MenuDish(id: "Odd", title: "Odd", price: "ten", description: "", imageURL: nil, category: "")
		#expect(odd.priceValue == 0)
	}

	// MARK: - Pricing

	@Test func deliveryAddsTheFeeTaxesAndTip() {
		let pricing = OrderPricing(subtotal: 20, fulfillment: .delivery, tip: .fifteen)

		#expect(pricing.deliveryFee == Decimal(string: "2.99"))
		#expect(pricing.taxes == 2)
		#expect(pricing.tip == 3)
		#expect(pricing.total == Decimal(string: "27.99"))
	}

	@Test func pickupHasNoFeeAndNoTip() {
		let pricing = OrderPricing(subtotal: 20, fulfillment: .pickup, tip: .twenty)

		#expect(pricing.deliveryFee == 0)
		#expect(pricing.tip == 0)
		#expect(pricing.total == 22)
	}

	@Test func anEmptyOrderCostsNothing() {
		#expect(OrderPricing(subtotal: 0, fulfillment: .delivery, tip: .fifteen).total == 0)
	}

	@Test func amountsAreRoundedToTheCent() {
		let pricing = OrderPricing(subtotal: Decimal(string: "12.55")!, fulfillment: .delivery, tip: .fifteen)

		#expect(pricing.taxes == Decimal(string: "1.26"))
		#expect(pricing.tip == Decimal(string: "1.88"))
	}

	@Test(arguments: [(TipChoice.none, "0"), (.ten, "2"), (.fifteen, "3"), (.twenty, "4")])
	func tipChipsShowTheirAmount(choice: TipChoice, expected: String) {
		#expect(OrderPricing.tipAmount(choice, on: 20) == Decimal(string: expected))
	}
}
