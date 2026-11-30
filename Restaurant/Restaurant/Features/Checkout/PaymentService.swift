import Foundation

/// Proof that an order was paid.
struct PaymentReceipt: Codable, Hashable {
	let id: String
	let amount: Decimal
	let method: PaymentMethod
	let date: Date
}

enum PaymentError: Error, Equatable {
	case declined
}

/// Takes the payment for an order. A protocol, so the demo's simulated
/// payment can be swapped for a real provider (Stripe with Apple Pay, for
/// example), which needs a server and a merchant account this app doesn't have.
protocol PaymentService: Sendable {
	func charge(_ amount: Decimal, with method: PaymentMethod) async throws -> PaymentReceipt
}

/// Waits a moment, as a real payment would, then succeeds. No money moves.
struct SimulatedPaymentService: PaymentService {
	var delay: Duration = .milliseconds(900)

	func charge(_ amount: Decimal, with method: PaymentMethod) async throws -> PaymentReceipt {
		try await Task.sleep(for: delay)
		return PaymentReceipt(id: "demo-\(UUID().uuidString.prefix(8))", amount: amount, method: method, date: .now)
	}
}
