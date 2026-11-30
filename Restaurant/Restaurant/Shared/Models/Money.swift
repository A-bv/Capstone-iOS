import Foundation

/// Prices are kept as `Decimal`, never `Double`, so totals don't drift by a
/// cent. The restaurant is in Chicago, so amounts are in US dollars, written
/// in the user's own number format.
enum Money {
	static let currencyCode = "USD"

	static func format(_ amount: Decimal) -> String {
		amount.formatted(.currency(code: currencyCode))
	}

	/// Rounds to the cent, the way a receipt does.
	static func rounded(_ amount: Decimal) -> Decimal {
		var value = amount
		var result = Decimal()
		NSDecimalRound(&result, &value, 2, .plain)
		return result
	}
}
