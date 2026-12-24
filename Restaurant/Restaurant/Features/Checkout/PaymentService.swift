import Foundation

enum PaymentError: Error, Equatable {
	case declined
}

/// Takes the payment for an order. A protocol, so the demo's simulated
/// payment can be swapped for a real provider (Stripe with Apple Pay, for
/// example), which needs a server and a merchant account this app doesn't have.
protocol PaymentService: Sendable {
	func charge(_ amount: Decimal, with method: PaymentMethod) async throws
}

/// Waits a moment, as a real payment would, then succeeds. No money moves.
struct SimulatedPaymentService: PaymentService {
	var delay: Duration = .milliseconds(900)

	func charge(_ amount: Decimal, with method: PaymentMethod) async throws {
		try await Task.sleep(for: delay)
	}
}
