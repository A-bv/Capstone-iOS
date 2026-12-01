import ActivityKit
import Foundation
import OSLog

/// Shows a placed order on the Lock Screen and in the Dynamic Island while it
/// travels, through ActivityKit. The tracker calls it at each step.
@MainActor
final class LiveActivityPresenter: OrderActivityPresenting {
	func start(_ order: PlacedOrder) {
		guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
		let attributes = OrderActivityAttributes(
			orderID: order.id.uuidString,
			orderNumber: order.number,
			dishSummary: order.dishSummary,
			itemCount: order.itemCount,
			isDelivery: order.fulfillment == .delivery
		)
		do {
			_ = try Activity.request(attributes: attributes, content: content(for: order), pushType: nil)
		} catch {
			Self.logger.error("No Live Activity for order \(order.number): \(String(describing: error), privacy: .public)")
		}
	}

	func update(_ order: PlacedOrder) {
		let orderID = order.id.uuidString
		let content = content(for: order)
		Task { await Self.update(orderID: orderID, with: content) }
	}

	func end(_ order: PlacedOrder) {
		let orderID = order.id.uuidString
		let content = content(for: order)
		// A delivered order stays on the Lock Screen a little while; a
		// cancelled one leaves at once.
		let dismissal: ActivityUIDismissalPolicy = order.isCancelled ? .immediate : .after(.now.addingTimeInterval(15 * 60))
		Task { await Self.end(orderID: orderID, with: content, dismissal: dismissal) }
	}

	// An activity isn't Sendable, so it's looked up and changed off the main
	// actor, in one place. Looking it up by the order's ID among the app's
	// activities also finds one started before a relaunch.

	private nonisolated static func update(orderID: String, with content: ActivityContent<OrderActivityAttributes.ContentState>) async {
		for activity in Activity<OrderActivityAttributes>.activities where activity.attributes.orderID == orderID {
			await activity.update(content)
		}
	}

	private nonisolated static func end(orderID: String, with content: ActivityContent<OrderActivityAttributes.ContentState>, dismissal: ActivityUIDismissalPolicy) async {
		for activity in Activity<OrderActivityAttributes>.activities where activity.attributes.orderID == orderID {
			await activity.end(content, dismissalPolicy: dismissal)
		}
	}

	private func content(for order: PlacedOrder) -> ActivityContent<OrderActivityAttributes.ContentState> {
		let state = OrderActivityAttributes.ContentState(
			step: order.status.rawValue,
			stepDate: order.date(of: order.status) ?? order.placedAt,
			estimatedArrival: order.estimatedArrival,
			isCancelled: order.isCancelled
		)
		// Past the arrival time by half an hour, the system dims it as stale.
		return ActivityContent(state: state, staleDate: order.estimatedArrival.addingTimeInterval(30 * 60))
	}

	private static var logger: Logger {
		Logger(subsystem: Bundle.main.bundleIdentifier ?? "Restaurant", category: "LiveActivity")
	}
}
