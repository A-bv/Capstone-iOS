import ActivityKit
import Foundation

/// An order on its way, as the Lock Screen and the Dynamic Island show it.
/// Compiled into both the app, which starts and updates the activity, and
/// the OrderActivity extension, which draws it, so it holds plain values only.
struct OrderActivityAttributes: ActivityAttributes {
	struct ContentState: Codable, Hashable {
		/// The step reached: 0 confirmed, 1 in the kitchen, 2 on the way (or
		/// ready to collect), 3 delivered (or picked up). `OrderStatus.rawValue`.
		var step: Int
		/// When that step was reached.
		var stepDate: Date
		var estimatedArrival: Date
		var isCancelled: Bool
	}

	/// The app's `PlacedOrder.ID`, to find the activity again after a relaunch.
	let orderID: String
	let orderNumber: Int
	/// "Bruschetta and Pasta".
	let dishSummary: String
	let itemCount: Int
	let isDelivery: Bool

	static let stepCount = 4
}
