import Foundation
import Observation

/// Pays for the order in the cart. It decides what still stands in the way
/// (a guest who hasn't signed in, no address), takes the payment through the
/// payment service, places the order with the tracker and empties the cart.
@MainActor
@Observable
final class CheckoutViewModel {
	/// What must be fixed before paying, in the order the customer meets it.
	enum Blocker: Equatable {
		case emptyOrder
		case needsAccount
		case needsAddress
	}

	private(set) var isPaying = false
	var failureMessage: String?

	private let order: OrderStore
	private let addresses: AddressStore
	private let accounts: AccountStore
	private let tracker: TrackingStore
	private let payment: PaymentService
	private let router: Router
	private let applePay: ApplePayAvailability

	init(
		order: OrderStore,
		addresses: AddressStore,
		accounts: AccountStore,
		tracker: TrackingStore,
		payment: PaymentService,
		router: Router,
		applePay: ApplePayAvailability
	) {
		self.order = order
		self.addresses = addresses
		self.accounts = accounts
		self.tracker = tracker
		self.payment = payment
		self.router = router
		self.applePay = applePay
	}

	/// The way to pay that is used: the chosen one, or the card while
	/// Apple Pay can't be used. The choice itself is kept, so it comes
	/// back if Apple Pay turns out to be available.
	var paymentMethod: PaymentMethod {
		applePay.canUse ? order.paymentMethod : .card
	}

	var blocker: Blocker? {
		if order.isEmpty { return .emptyOrder }
		if !accounts.isSignedIn { return .needsAccount }
		if order.fulfillment == .delivery, addresses.selected == nil { return .needsAddress }
		return nil
	}

	/// What the bar's button does. Decided when it is pressed: with a keyboard,
	/// iOS kept running "Sign in" once the same button had become "Pay".
	func takeNextStep(signIn: () -> Void, addAddress: () -> Void, pay: () -> Void) {
		switch blocker {
		case .needsAccount: signIn()
		case .needsAddress: addAddress()
		case .emptyOrder: break
		case nil: pay()
		}
	}

	/// Charges the total, places the order and opens its confirmation. The
	/// order is the one on screen when Pay was tapped, whatever changes while
	/// the payment goes through.
	/// Returns the order, or nil when something stood in the way or the
	/// payment failed, in which case `failureMessage` says why.
	@discardableResult
	func pay() async -> PlacedOrder? {
		guard blocker == nil, !isPaying else { return nil }
		isPaying = true
		defer { isPaying = false }

		let lines = order.lines
		let pricing = order.pricing
		let fulfillment = order.fulfillment
		let address = fulfillment == .delivery ? addresses.selected?.summary : nil
		let note = order.kitchenNote
		let method = paymentMethod
		do {
			try await payment.charge(pricing.total, with: method)
		} catch {
			failureMessage = String(localized: "The payment didn't go through. Nothing was charged; try again or choose another way to pay.")
			return nil
		}

		// Logged out meanwhile, which erases the person's orders: this one
		// must not show up for the next person.
		guard accounts.isSignedIn else { return nil }

		let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
		let placed = tracker.place(
			lines: lines,
			pricing: pricing,
			fulfillment: fulfillment,
			address: address,
			kitchenNote: trimmedNote.isEmpty ? nil : trimmedNote,
			paymentMethod: method
		)
		order.remove(paid: lines, note: note)
		router.showConfirmation(for: placed.id)
		return placed
	}
}
