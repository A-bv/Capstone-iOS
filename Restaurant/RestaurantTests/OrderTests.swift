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

	@Test func aQuantityOfZeroTakesTheDishOut() throws {
		let order = OrderStore()
		order.add(bruschetta, quantity: 5)
		order.setQuantity(0, of: try #require(order.lines.first).id)

		#expect(order.isEmpty)
		#expect(order.quantity(of: bruschetta) == 0)
	}

	@Test func extrasMakeAnotherLineAndAddToThePrice() throws {
		let order = OrderStore()
		let tzatziki = try #require(DishExtra.options(forCategory: "mains").first { $0.id == "tzatziki" })
		order.add(pasta)
		order.add(pasta, quantity: 2, extras: [tzatziki])
		order.add(pasta, extras: [tzatziki])

		#expect(order.lines.count == 2)
		#expect(order.quantity(of: pasta) == 4)
		#expect(order.lines.last?.quantity == 3)
		#expect(order.lines.last?.lineTotal == Decimal(string: "40.50"), "3 × (12.50 + 1.00)")
		#expect(order.lines.last?.extrasSummary == tzatziki.name)
	}

	@Test func theCartChangesOneLineWithoutTouchingTheOther() throws {
		let order = OrderStore()
		let tzatziki = try #require(DishExtra.options(forCategory: "mains").first)
		order.add(pasta)
		order.add(pasta, extras: [tzatziki])
		let plain = try #require(order.lines.first)

		order.setQuantity(4, of: plain.id)
		#expect(order.lines.map(\.quantity) == [4, 1], "By several at once, as VoiceOver can")
		order.setQuantity(0, of: plain.id)

		#expect(order.lines.count == 1)
		#expect(order.lines.first?.extras == [tzatziki])
	}

	@Test func aCartRowKeepsItsIDWhenItsExtrasChange() throws {
		let order = OrderStore()
		let tzatziki = try #require(DishExtra.options(forCategory: "mains").first)
		order.add(bruschetta)
		order.add(pasta)
		order.add(pasta, extras: [tzatziki])
		let before = order.rows.map(\.id)
		#expect(Set(before).count == 3)

		order.toggleExtra(tzatziki, in: order.lines[0].id)
		#expect(order.rows.map(\.id) == before)
	}

	@Test func tickingAnExtraInTheCartChangesTheLineInPlace() throws {
		let order = OrderStore()
		let tzatziki = try #require(DishExtra.options(forCategory: "mains").first { $0.id == "tzatziki" })
		order.add(bruschetta)
		order.add(pasta, quantity: 2)
		let line = try #require(order.lines.last)

		order.toggleExtra(tzatziki, in: line.id)
		#expect(order.lines.map(\.dish.id) == ["Bruschetta", "Pasta"], "The line keeps its place")
		#expect(order.lines.last?.extras == [tzatziki])
		#expect(order.lines.last?.lineTotal == Decimal(string: "27.00"), "2 × (12.50 + 1.00)")

		order.toggleExtra(tzatziki, in: try #require(order.lines.last).id)
		#expect(order.lines.last?.extras.isEmpty == true)
	}

	@Test func tickingAnExtraThatMatchesAnotherLineJoinsThem() throws {
		let order = OrderStore()
		let tzatziki = try #require(DishExtra.options(forCategory: "mains").first { $0.id == "tzatziki" })
		order.add(pasta, extras: [tzatziki])
		order.add(pasta, quantity: 2)
		let plain = try #require(order.lines.last)

		order.toggleExtra(tzatziki, in: plain.id)
		#expect(order.lines.count == 1)
		#expect(order.lines.first?.quantity == 3)
	}

	@Test func anOrderSavedBeforeExtrasStillLoads() throws {
		let json = Data(#"{"dish":{"id":"Pasta","title":"Pasta","price":"10","description":"","category":"mains"},"quantity":2}"#.utf8)
		let line = try JSONDecoder().decode(OrderLine.self, from: json)
		#expect(line.extras.isEmpty)
		#expect(line.lineTotal == 20)
	}

	// MARK: - Dish facts

	@Test func theFeedsMistakesAreCorrected() {
		let dessert = MenuTransformer().transform(MenuItem(title: "Lemon Desert", image: "i", price: "10", itemDescription: "Cake.", category: "desserts"))
		let fish = MenuTransformer().transform(MenuItem(title: "Grilled Fish", image: "i", price: "10", itemDescription: "Our Bruschetta is made from grilled bread", category: "mains"))

		#expect(dessert.id == "Lemon Desert", "The id stays the feed's, so saved orders still match")
		#expect(dessert.title != "Lemon Desert")
		#expect(!fish.description.contains("Bruschetta"))
	}

	@Test(arguments: ["Greek Salad", "Bruschetta", "Grilled Fish", "Pasta", "Lemon Desert"])
	func everyDishOfTheFeedHasItsFacts(title: String) throws {
		let facts = try #require(DishFacts.for(feedTitle: title))
		#expect(!facts.ingredients.isEmpty)
		#expect(facts.calories > 0)
	}

	@Test func everyCourseOffersSaucesAndExtras() {
		for course in ["starters", "mains", "desserts"] {
			let options = DishExtra.options(forCategory: course)
			#expect(options.contains { $0.kind == .sauce }, "\(course) has a sauce")
			#expect(options.contains { $0.kind == .extra }, "\(course) has an extra")
		}
	}

	@Test func subtotalAddsEveryLine() {
		let order = OrderStore()
		order.add(bruschetta, quantity: 2)
		order.add(pasta)

		#expect(order.subtotal == Decimal(string: "32.50"))
	}

	@Test func clearForgetsTheOrderAndItsChoices() {
		let order = OrderStore()
		order.add(pasta)
		order.fulfillment = .pickup
		order.tip = .none
		order.paymentMethod = .card
		order.kitchenNote = "No basil"
		order.clear()

		#expect(order.isEmpty)
		#expect(order.kitchenNote.isEmpty)
		#expect(order.fulfillment == .delivery)
		#expect(order.tip == .fifteen)
		#expect(order.paymentMethod == .applePay)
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
