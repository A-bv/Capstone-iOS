import Foundation
import Testing
@testable import Restaurant

@MainActor
struct CheckoutTests {
	private let defaults: UserDefaults
	private let bruschetta = MenuDish(id: "Bruschetta", title: "Bruschetta", price: "10", description: "", imageURL: nil, category: "starters")
	private let pasta = MenuDish(id: "Pasta", title: "Pasta", price: "10", description: "", imageURL: nil, category: "mains")

	init() {
		let suite = "CheckoutTests-\(UUID().uuidString)"
		defaults = UserDefaults(suiteName: suite)!
		defaults.removePersistentDomain(forName: suite)
	}

	// MARK: - Addresses

	@Test func aNewAddressBecomesTheOneToDeliverTo() {
		let book = AddressStore(defaults: defaults)
		let home = DeliveryAddress(street: "742 Lemon Grove Ave", details: "Apt 4B", city: "Chicago")
		let work = DeliveryAddress(street: "120 Olive St", city: "Chicago")
		book.add(home)
		book.add(work)

		#expect(book.selected == work)
		book.select(home.id)
		#expect(book.selected == home)
		#expect(home.summary == "742 Lemon Grove Ave, Apt 4B")
	}

	@Test func anIncompleteAddressIsNotSaved() {
		let book = AddressStore(defaults: defaults)
		book.add(DeliveryAddress(street: " ", city: "Chicago"))
		#expect(book.addresses.isEmpty)
	}

	@Test func addressesAndTheirInstructionsSurviveARelaunch() {
		let book = AddressStore(defaults: defaults)
		book.add(DeliveryAddress(street: "742 Lemon Grove Ave", city: "Chicago", instructions: "Ring twice"))

		let relaunched = AddressStore(defaults: defaults)
		#expect(relaunched.addresses.count == 1)
		#expect(relaunched.selected?.instructions == "Ring twice")
	}

	@Test func theOldSharedNoteMovesOntoTheChosenAddress() throws {
		struct OldAddress: Encodable { let id: UUID; let label: String; let street: String; let details: String; let city: String }
		struct OldBook: Encodable { let addresses: [OldAddress]; let selectedID: UUID?; let courierNote: String }
		let home = OldAddress(id: UUID(), label: "Home", street: "742 Lemon Grove Ave", details: "", city: "Chicago")
		defaults.set(try JSONEncoder().encode(OldBook(addresses: [home], selectedID: home.id, courierNote: "Ring twice")), forKey: "addressBook")

		let book = AddressStore(defaults: defaults)
		#expect(book.selected?.instructions == "Ring twice")
		#expect(book.selected?.street == "742 Lemon Grove Ave")
	}

	@Test func anAddressShowsItsPostalCodeBeforeTheCity() {
		let address = DeliveryAddress(street: "742 Lemon Grove Ave", postalCode: "60601", city: "Chicago")
		#expect(address.summary == "742 Lemon Grove Ave")
		#expect(address.locality == "60601 Chicago")
	}

	@Test(arguments: [
		("742 Lemon Grove Ave", true),
		("12 B St", true),
		("Lemon Grove Ave", false),
		("742", false),
		("  ", false),
	])
	func aStreetNeedsANumberAndAName(street: String, isValid: Bool) {
		#expect(AddressValidator.isValidStreet(street) == isValid)
	}

	@Test(arguments: [
		("60601", true),
		("60601-1234", true),
		(" 60601 ", true),
		("6060", false),
		("606011", false),
		("75001A", false),
		("", false),
	])
	func aPostalCodeIsAZIPCode(code: String, isValid: Bool) {
		#expect(AddressValidator.isValidPostalCode(code) == isValid)
	}

	@Test(arguments: [
		("Chicago", true),
		("St. Charles", true),
		("O'Fallon", true),
		("Winston-Salem", true),
		("Chicago 2", false),
		("C", false),
		("", false),
	])
	func aCityIsMadeOfLetters(city: String, isValid: Bool) {
		#expect(AddressValidator.isValidCity(city) == isValid)
	}

	@Test func anAddressIsValidOnlyWhenEveryRequiredFieldIs() {
		let address = DeliveryAddress(street: "742 Lemon Grove Ave", postalCode: "60601", city: "Chicago", instructions: "Ring twice")
		#expect(AddressValidator.isValid(address))
		var tooLong = address
		tooLong.instructions = String(repeating: "a", count: AddressValidator.instructionsLimit + 1)
		#expect(!AddressValidator.isValid(tooLong))
		var noCode = address
		noCode.postalCode = ""
		#expect(!AddressValidator.isValid(noCode))
	}

	@Test func removingTheChosenAddressFallsBackToAnother() {
		let book = AddressStore(defaults: defaults)
		let home = DeliveryAddress(street: "1 A St", city: "Chicago")
		let work = DeliveryAddress(street: "2 B St", city: "Chicago")
		book.add(home)
		book.add(work)
		book.remove(work.id)
		#expect(book.selected == home)
	}

	// MARK: - Paying

	/// `press` stays the same throughout: with a keyboard, iOS keeps the
	/// action the button had before signing in.
	@Test func whatStandsInTheWayOfPaying() {
		let checkout = makeCheckout()
		var steps: [String] = []
		let press = { checkout.viewModel.takeNextStep(signIn: { steps.append("sign in") }, addAddress: { steps.append("address") }, pay: { steps.append("pay") }) }
		#expect(checkout.viewModel.blocker == .emptyOrder)
		press()

		checkout.order.add(bruschetta)
		#expect(checkout.viewModel.blocker == .needsAccount, "A guest signs in first")
		press()

		checkout.accounts.signUp(name: "Jane", email: "jane@example.com")
		#expect(checkout.viewModel.blocker == .needsAddress)
		press()

		checkout.order.fulfillment = .pickup
		#expect(checkout.viewModel.blocker == nil, "Pickup needs no address")
		press()
		#expect(steps == ["sign in", "address", "pay"])
	}

	@Test func payingPlacesTheOrderAndOpensItsConfirmation() async throws {
		let checkout = makeCheckout(signedIn: true, address: true)
		checkout.order.add(bruschetta, quantity: 2)
		let total = checkout.order.pricing.total

		let placed = try #require(await checkout.viewModel.pay())

		#expect(placed.pricing.total == total)
		#expect(placed.address == "742 Lemon Grove Ave, Apt 4B")
		#expect(checkout.tracker.orders.map(\.id) == [placed.id])
		#expect(checkout.order.isEmpty)
		#expect(checkout.router.path == [.confirmation(placed.id)])
	}

	@Test func theNoteForTheKitchenStaysWithTheOrder() async throws {
		let checkout = makeCheckout(signedIn: true, address: true)
		checkout.order.add(bruschetta)
		checkout.order.kitchenNote = " Nut allergy\n"

		let placed = try #require(await checkout.viewModel.pay())

		#expect(placed.kitchenNote == "Nut allergy")
		#expect(checkout.order.kitchenNote.isEmpty)
		#expect(makeTracker().order(placed.id)?.kitchenNote == "Nut allergy", "Kept after a relaunch")
	}

	@Test func anOrderSavedBeforeNotesWereKeptStillLoads() throws {
		let placed = place(on: makeTracker())
		let saved = try #require(String(data: defaults.data(forKey: "orderHistory") ?? Data(), encoding: .utf8))
		#expect(!saved.contains("kitchenNote"), "Without a note, the order is saved as before")
		#expect(makeTracker().order(placed.id)?.kitchenNote == nil)
	}

	@Test func whatChangesDuringThePaymentIsNotInTheOrder() async throws {
		let payment = InterruptedPayment()
		let checkout = makeCheckout(signedIn: true, address: true, payment: payment)
		checkout.order.add(bruschetta, quantity: 2)
		let total = checkout.order.pricing.total
		payment.meanwhile = {
			checkout.order.add(bruschetta)
			checkout.order.add(pasta)
			checkout.order.fulfillment = .pickup
			checkout.order.paymentMethod = .card
			checkout.addresses.add(DeliveryAddress(street: "120 Olive St", city: "Chicago"))
			checkout.order.kitchenNote = "Nut allergy"
		}

		let placed = try #require(await checkout.viewModel.pay())

		#expect(placed.lines == [OrderLine(dish: bruschetta, quantity: 2)])
		#expect(placed.pricing.total == total)
		#expect(placed.fulfillment == .delivery)
		#expect(placed.paymentMethod == .applePay)
		#expect(placed.address == "742 Lemon Grove Ave, Apt 4B")
		#expect(placed.kitchenNote == nil)
		#expect(checkout.order.lines == [OrderLine(dish: bruschetta, quantity: 1), OrderLine(dish: pasta, quantity: 1)], "What wasn't paid for stays")
		#expect(checkout.order.kitchenNote == "Nut allergy")
	}

	@Test func loggingOutDuringThePaymentLeavesNoOrderBehind() async {
		let payment = InterruptedPayment()
		let checkout = makeCheckout(signedIn: true, address: true, payment: payment)
		checkout.order.add(bruschetta)
		payment.meanwhile = { checkout.accounts.logOut() }

		#expect(await checkout.viewModel.pay() == nil)
		#expect(checkout.tracker.orders.isEmpty)
	}

	@Test func aPickupOrderHasNoAddress() async throws {
		let checkout = makeCheckout(signedIn: true, address: true)
		checkout.order.add(pasta)
		checkout.order.fulfillment = .pickup

		let placed = try #require(await checkout.viewModel.pay())
		#expect(placed.address == nil)
	}

	@Test func aDeclinedPaymentKeepsTheOrder() async {
		let checkout = makeCheckout(signedIn: true, address: true, payment: StubPayment(declines: true))
		checkout.order.add(bruschetta)

		#expect(await checkout.viewModel.pay() == nil)
		#expect(checkout.viewModel.failureMessage != nil)
		#expect(checkout.order.itemCount == 1)
		#expect(checkout.tracker.orders.isEmpty)
		#expect(checkout.router.path.isEmpty)
	}

	@Test func applePayIsOfferedOnlyOnceTheSystemAllowsIt() {
		#expect(!ApplePayAvailability().canUse)
		#expect(ApplePayAvailability(isAvailable: true).canUse)
		#expect(!ApplePayAvailability(isAvailable: false).canUse)
	}

	@Test func withoutApplePayTheCardIsChosen() {
		let applePay = ApplePayAvailability(isAvailable: false)
		let checkout = makeCheckout(applePay: applePay)
		#expect(applePay.paymentMethods == [.card])
		#expect(checkout.viewModel.paymentMethod == .card)
		#expect(checkout.order.paymentMethod == .applePay, "The choice is kept for when Apple Pay is available")
	}

	@Test func anOrderBuiltBeforeTheAnswerOffersApplePayOnceItComes() async {
		let applePay = ApplePayAvailability(ask: { true })
		let checkout = makeCheckout(applePay: applePay)
		#expect(applePay.paymentMethods == [.card])

		await applePay.check()

		#expect(applePay.paymentMethods == PaymentMethod.allCases)
		#expect(checkout.viewModel.paymentMethod == .applePay)
	}

	// MARK: - Tracking

	@Test func aPlacedOrderStartsConfirmedAndWalksEveryStep() {
		let tracker = makeTracker()
		let order = place(on: tracker)

		#expect(tracker.order(order.id)?.status == .confirmed)
		for expected in [OrderStatus.preparing, .onTheWay, .delivered] {
			tracker.advance(order.id)
			#expect(tracker.order(order.id)?.status == expected)
		}
		tracker.advance(order.id)
		#expect(tracker.order(order.id)?.status == .delivered, "A delivered order stays delivered")
		#expect(tracker.activeOrder == nil)
	}

	@Test func theKitchenWaitsWhileSomeoneDecidesWhetherToCancel() async throws {
		let tracker = TrackingStore(defaults: defaults, stepDuration: .milliseconds(50))
		let order = place(on: tracker)
		tracker.hold(order.id)
		try await Task.sleep(for: .milliseconds(200))
		#expect(tracker.canCancel(order.id))

		tracker.resume(order.id)
		for _ in 0..<100 where tracker.canCancel(order.id) { try await Task.sleep(for: .milliseconds(50)) }
		#expect(!tracker.canCancel(order.id), "Once closed, the order moves on")
	}

	@Test func anOrderTellsWhatChangedAndNothingElse() {
		let confirmed = PlacedOrder(number: 1, lines: [], pricing: OrderPricing(subtotal: 10, fulfillment: .pickup, tip: .none), fulfillment: .pickup, address: nil, paymentMethod: .card, placedAt: .now)
		var order = confirmed
		#expect(order.news(since: confirmed) == nil)

		order.advance(at: .now)
		#expect(order.news(since: confirmed) == String(localized: "Your dishes are being prepared."))
		let preparing = order
		order.advance(at: .now)
		#expect(order.news(since: preparing) == String(localized: "Ready to collect"))

		var cancelled = confirmed
		cancelled.cancel()
		#expect(cancelled.news(since: confirmed) == String(localized: "Order cancelled"))
	}

	@Test func progressSaysTheStepTheOrderIsAt() {
		var order = PlacedOrder(number: 1, lines: [], pricing: OrderPricing(subtotal: 10, fulfillment: .pickup, tip: .none), fulfillment: .pickup, address: nil, paymentMethod: .card, placedAt: .now)
		for step in 1...4 {
			let state = step == 4 ? String(localized: "Completed") : String(localized: "In progress")
			#expect(order.progress == "\(String(localized: "Step \(step) of \(4)")), \(order.status.title(for: .pickup)), \(state)")
			order.advance(at: .now)
		}
	}

	@Test func anOrderCanBeCancelledOnlyBeforeTheKitchenStarts() {
		let tracker = makeTracker()
		let order = place(on: tracker)
		#expect(tracker.canCancel(order.id))

		tracker.advance(order.id)
		#expect(!tracker.canCancel(order.id))
		tracker.cancel(order.id)
		#expect(tracker.order(order.id)?.isCancelled == false)
	}

	@Test func historySurvivesARelaunchNewestFirst() {
		let tracker = makeTracker()
		let first = place(on: tracker)
		let second = place(on: tracker)

		let relaunched = makeTracker()
		#expect(relaunched.orders.map(\.id) == [second.id, first.id])
	}

	@Test func aRelaunchMovesAnOrderThroughTheStepsThatCameDue() throws {
		let placedAt = Date.now.addingTimeInterval(-60)
		save(orderPlacedAt: placedAt)
		let presenter = ActivitySpy()

		let order = try #require(TrackingStore(defaults: defaults, stepDuration: .seconds(25), activityPresenter: presenter).orders.first)
		#expect(order.status == .onTheWay)
		#expect(order.date(of: .preparing) == placedAt.addingTimeInterval(25))
		#expect(order.date(of: .onTheWay) == placedAt.addingTimeInterval(50))
		#expect(presenter.events == ["update"], "The Lock Screen goes straight to the step it's at")
		#expect(makeTracker().orders.first?.status == .onTheWay, "The step is saved")
	}

	@Test func anOldOrderIsDeliveredWithTheDatesItWasDue() throws {
		let placedAt = Date.now.addingTimeInterval(-3600)
		save(orderPlacedAt: placedAt)
		let presenter = ActivitySpy()

		let order = try #require(TrackingStore(defaults: defaults, stepDuration: .seconds(25), activityPresenter: presenter).orders.first)
		#expect(order.status == .delivered)
		#expect(order.date(of: .delivered) == placedAt.addingTimeInterval(75))
		#expect(presenter.events == ["end"])
	}

	@Test func comingBackToTheAppLeavesAHeldOrderAlone() {
		let tracker = TrackingStore(defaults: defaults, stepDuration: .seconds(25))
		let held = place(on: tracker)
		let other = place(on: tracker)
		tracker.hold(held.id)

		tracker.catchUp(at: .now.addingTimeInterval(30))
		#expect(tracker.order(held.id)?.status == .confirmed)
		#expect(tracker.order(other.id)?.status == .preparing)

		tracker.resume(held.id, at: .now.addingTimeInterval(60))
		tracker.catchUp(at: .now.addingTimeInterval(80))
		#expect(tracker.order(held.id)?.status == .confirmed, "Its step starts again once the person decided")
		tracker.catchUp(at: .now.addingTimeInterval(90))
		#expect(tracker.order(held.id)?.status == .preparing)
	}

	@Test func theTimeSpentDecidingDoesNotCountAfterARelaunch() throws {
		save(orderPlacedAt: .now.addingTimeInterval(-60))
		let tracker = makeTracker()
		let id = try #require(tracker.orders.first?.id)
		tracker.hold(id)
		tracker.resume(id)

		let relaunched = TrackingStore(defaults: defaults, stepDuration: .seconds(25))
		#expect(relaunched.order(id)?.status == .confirmed)
	}

	@Test func anOrderMovesOnWhenTheClockIsSetBack() async throws {
		save(orderPlacedAt: .now.addingTimeInterval(3600))
		let tracker = TrackingStore(defaults: defaults, stepDuration: .milliseconds(50))
		for _ in 0..<100 where tracker.activeOrder != nil { try await Task.sleep(for: .milliseconds(50)) }
		#expect(tracker.activeOrder == nil)
	}

	@Test func theLiveActivityFollowsTheOrder() {
		let tracker = makeTracker()
		let presenter = ActivitySpy()
		tracker.activityPresenter = presenter
		let order = place(on: tracker)
		(0..<3).forEach { _ in tracker.advance(order.id) }

		#expect(presenter.events == ["start", "update", "update", "end"])
	}

	@Test func aForgottenOrderLeavesTheLockScreenAtOnce() {
		let tracker = makeTracker()
		let presenter = ActivitySpy()
		tracker.activityPresenter = presenter
		place(on: tracker)
		tracker.removeAll()

		#expect(presenter.events == ["start", "end at once"])
	}

	@Test func pickupNamesItsLastStepsDifferently() {
		// Compared to the delivery names rather than to English text, so the
		// test passes whatever the simulator's language.
		#expect(OrderStatus.onTheWay.title(for: .pickup) != OrderStatus.onTheWay.title(for: .delivery))
		#expect(OrderStatus.delivered.title(for: .pickup) != OrderStatus.delivered.title(for: .delivery))
		#expect(OrderStatus.confirmed.title(for: .pickup) == OrderStatus.confirmed.title(for: .delivery))
	}

	// MARK: - Feedback

	@Test func feedbackIsKeptOncePerOrder() {
		let store = FeedbackStore(defaults: defaults)
		let id = UUID()
		store.submit(Feedback(orderID: id, rating: 4, highlights: [.taste], note: "", date: .now))
		store.submit(Feedback(orderID: id, rating: 5, highlights: [], note: "Lovely", date: .now))

		#expect(store.entries.count == 1)
		#expect(store.entries.first?.rating == 5)
		#expect(FeedbackStore(defaults: defaults).hasFeedback(for: id))
	}

	@Test func aRatingOutsideOneToFiveIsIgnored() {
		let store = FeedbackStore(defaults: defaults)
		store.submit(Feedback(orderID: UUID(), rating: 0, highlights: [], note: "", date: .now))
		#expect(store.entries.isEmpty)
	}

	// MARK: - Helpers

	private struct Checkout {
		let viewModel: CheckoutViewModel
		let order: OrderStore
		let addresses: AddressStore
		let accounts: AccountStore
		let tracker: TrackingStore
		let router: Router
	}

	private func makeCheckout(signedIn: Bool = false, address: Bool = false, payment: any PaymentService = StubPayment(declines: false), applePay: ApplePayAvailability = ApplePayAvailability(isAvailable: true)) -> Checkout {
		let order = OrderStore()
		let addresses = AddressStore(defaults: defaults)
		let accounts = AccountStore(defaults: defaults, appleUserID: MemorySecret())
		let tracker = makeTracker()
		let router = Router()
		if signedIn {
			accounts.signUp(name: "Jane", email: "jane@example.com")
		}
		if address {
			addresses.add(DeliveryAddress(street: "742 Lemon Grove Ave", details: "Apt 4B", city: "Chicago"))
		}
		let viewModel = CheckoutViewModel(
			order: order,
			addresses: addresses,
			accounts: accounts,
			tracker: tracker,
			payment: payment,
			router: router,
			applePay: applePay
		)
		return Checkout(viewModel: viewModel, order: order, addresses: addresses, accounts: accounts, tracker: tracker, router: router)
	}

	/// An order saved by an earlier launch of the app.
	private func save(orderPlacedAt date: Date) {
		let order = PlacedOrder(number: 1, lines: [OrderLine(dish: bruschetta, quantity: 1)], pricing: OrderPricing(subtotal: 10, fulfillment: .pickup, tip: .none), fulfillment: .pickup, address: nil, paymentMethod: .card, placedAt: date)
		DefaultsStorage(key: "orderHistory", defaults: defaults).save([order])
	}

	private func makeTracker() -> TrackingStore {
		TrackingStore(defaults: defaults, autoAdvance: false)
	}

	@discardableResult
	private func place(on tracker: TrackingStore) -> PlacedOrder {
		let lines = [OrderLine(dish: bruschetta, quantity: 1), OrderLine(dish: pasta, quantity: 1)]
		return tracker.place(
			lines: lines,
			pricing: OrderPricing(subtotal: 20, fulfillment: .delivery, tip: .fifteen),
			fulfillment: .delivery,
			address: "742 Lemon Grove Ave",
			paymentMethod: .applePay
		)
	}
}

/// Pays at once, or declines, without waiting like the simulated service.
private struct StubPayment: PaymentService {
	let declines: Bool

	func charge(_ amount: Decimal, with method: PaymentMethod) async throws {
		if declines { throw PaymentError.declined }
	}
}

/// Lets something else happen while the payment goes through.
@MainActor
private final class InterruptedPayment: PaymentService {
	var meanwhile: () -> Void = {}

	func charge(_ amount: Decimal, with method: PaymentMethod) async throws {
		meanwhile()
	}
}

@MainActor
private final class ActivitySpy: OrderActivityPresenting {
	private(set) var events: [String] = []
	func start(_ order: PlacedOrder) { events.append("start") }
	func update(_ order: PlacedOrder) { events.append("update") }
	func end(_ order: PlacedOrder, immediately: Bool) { events.append(immediately ? "end at once" : "end") }
}
