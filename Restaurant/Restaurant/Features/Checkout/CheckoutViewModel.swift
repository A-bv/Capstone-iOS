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
	private let addresses: AddressBook
	private let accounts: AccountStore
	private let tracker: OrderTracker
	private let payment: PaymentService
	private let router: Router
	private let applePay: ApplePayAvailability

	init(
		order: OrderStore,
		addresses: AddressBook,
		accounts: AccountStore,
		tracker: OrderTracker,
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

	/// Apple Pay shows only on a device that can pay with it. Read from the
	/// shared answer each time, so the order follows it when the system
	/// answers after this screen was built.
	var canUseApplePay: Bool { applePay.canUse }

	/// The way to pay that is used: the chosen one, or the card while
	/// Apple Pay can't be used. The choice itself is kept, so it comes
	/// back if Apple Pay turns out to be available.
	var paymentMethod: PaymentMethod {
		canUseApplePay ? order.paymentMethod : .card
	}

	var paymentMethods: [PaymentMethod] {
		canUseApplePay ? PaymentMethod.allCases : [.card]
	}

	var blocker: Blocker? {
		if order.isEmpty { return .emptyOrder }
		if !accounts.isSignedIn { return .needsAccount }
		if order.fulfillment == .delivery, addresses.selected == nil { return .needsAddress }
		return nil
	}

	/// Charges the total, places the order and opens its confirmation.
	/// Returns the order, or nil when something stood in the way or the
	/// payment failed, in which case `failureMessage` says why.
	@discardableResult
	func pay() async -> PlacedOrder? {
		guard blocker == nil, !isPaying else { return nil }
		isPaying = true
		defer { isPaying = false }

		let pricing = order.pricing
		do {
			_ = try await payment.charge(pricing.total, with: paymentMethod)
		} catch {
			failureMessage = String(localized: "The payment didn't go through. Nothing was charged; try again or choose another way to pay.")
			return nil
		}

		let note = order.kitchenNote.trimmingCharacters(in: .whitespacesAndNewlines)
		let placed = tracker.place(
			lines: order.lines,
			pricing: pricing,
			fulfillment: order.fulfillment,
			address: order.fulfillment == .delivery ? addresses.selected?.summary : nil,
			kitchenNote: note.isEmpty ? nil : note,
			paymentMethod: paymentMethod
		)
		order.clear()
		router.showConfirmation(for: placed.id)
		return placed
	}
}
