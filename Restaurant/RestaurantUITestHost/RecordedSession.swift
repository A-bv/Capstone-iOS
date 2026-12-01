import Foundation

/// Answers the menu request with `menu.json`, recorded from the live feed,
/// whose photo links point at copies bundled with this app. `{{fixtures}}`
/// in the recording becomes the bundle's resources folder at run time.
struct RecordedSession: DataSession {
	let isOffline: Bool

	func fetchData(from url: URL) async throws -> Data {
		if isOffline {
			throw URLError(.notConnectedToInternet)
		}
		guard let recording = Bundle.main.url(forResource: "menu", withExtension: "json"),
		      let resources = Bundle.main.resourceURL
		else {
			throw URLError(.fileDoesNotExist)
		}
		let text = try String(contentsOf: recording, encoding: .utf8)
			.replacingOccurrences(of: "{{fixtures}}", with: resources.absoluteString.trimmingCharacters(in: CharacterSet(charactersIn: "/")))
		return Data(text.utf8)
	}
}

/// Pays at once, or declines, so a UI test doesn't wait on the simulated
/// payment's delay.
struct InstantPaymentService: PaymentService {
	let declines: Bool

	func charge(_ amount: Decimal, with method: PaymentMethod) async throws -> PaymentReceipt {
		if declines { throw PaymentError.declined }
		return PaymentReceipt(id: "ui-test", amount: amount, method: method, date: .now)
	}
}
