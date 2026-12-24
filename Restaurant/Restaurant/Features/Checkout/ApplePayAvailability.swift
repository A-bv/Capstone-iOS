import Foundation
import Observation
import PassKit

/// Whether this iPhone can pay with Apple Pay. The system answers through
/// another process and can take its time, so the question is asked once, off
/// the main thread. Asking it while drawing a screen froze the app on an
/// iPhone whose answer never came.
@MainActor
@Observable
final class ApplePayAvailability {
	/// Nil until the system has answered.
	private(set) var isAvailable: Bool?

	/// Apple Pay is offered only once the system has said it can be used.
	/// Its button draws nothing on an iPhone that can't pay with it, so
	/// offering it early could leave the order with no way to pay.
	var canUse: Bool { isAvailable == true }

	var paymentMethods: [PaymentMethod] { canUse ? PaymentMethod.allCases : [.card] }

	private let ask: @Sendable () -> Bool

	/// - Parameters:
	///   - isAvailable: A known answer, for the UI test app and for tests.
	///   - ask: The question itself, the system's unless a test replaces it.
	init(isAvailable: Bool? = nil, ask: @escaping @Sendable () -> Bool = { PKPaymentAuthorizationController.canMakePayments() }) {
		self.isAvailable = isAvailable
		self.ask = ask
	}

	func check() async {
		guard isAvailable == nil else { return }
		let ask = ask
		isAvailable = await Task.detached(priority: .utility) { ask() }.value
	}
}
