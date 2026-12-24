import Foundation
import Observation

/// Shows an order's progress outside the app, on the Lock Screen and in the
/// Dynamic Island. A protocol so the tracker can be tested without ActivityKit.
@MainActor
protocol OrderActivityPresenting: AnyObject {
	func start(_ order: PlacedOrder)
	func update(_ order: PlacedOrder)
	/// - Parameter immediately: Removes it at once, instead of leaving it on
	///   the Lock Screen a little while.
	func end(_ order: PlacedOrder, immediately: Bool)
}

/// Places paid orders, moves them through their steps and keeps them as the
/// order history. With no restaurant server, the steps advance on a timer at
/// a demo pace, and catch up when the app opens; a real app would receive them
/// from the kitchen.
@MainActor
@Observable
final class TrackingStore {
	private(set) var orders: [PlacedOrder] = []

	/// The order still on its way, if any, for the menu's banner.
	var activeOrder: PlacedOrder? { orders.first { !$0.isFinished } }

	var activityPresenter: OrderActivityPresenting?

	private let store: DefaultsStorage<[PlacedOrder]>
	private let stepDuration: Duration
	private let autoAdvance: Bool
	private var timers: [PlacedOrder.ID: Task<Void, Never>] = [:]
	/// Orders whose clock is stopped, while the person decides on cancelling.
	private var held: Set<PlacedOrder.ID> = []

	init(
		defaults: UserDefaults = .standard,
		stepDuration: Duration = .seconds(25),
		autoAdvance: Bool = true,
		activityPresenter: OrderActivityPresenting? = nil
	) {
		self.store = DefaultsStorage(key: "orderHistory", defaults: defaults)
		self.stepDuration = stepDuration
		self.autoAdvance = autoAdvance
		self.activityPresenter = activityPresenter
		self.orders = store.load() ?? []
		catchUp()
	}

	func order(_ id: PlacedOrder.ID) -> PlacedOrder? {
		orders.first { $0.id == id }
	}

	@discardableResult
	func place(lines: [OrderLine], pricing: OrderPricing, fulfillment: Fulfillment, address: String?, kitchenNote: String? = nil, paymentMethod: PaymentMethod) -> PlacedOrder {
		let order = PlacedOrder(
			number: Int.random(in: 1000...9999),
			lines: lines,
			pricing: pricing,
			fulfillment: fulfillment,
			address: address,
			kitchenNote: kitchenNote,
			paymentMethod: paymentMethod,
			placedAt: .now
		)
		orders.insert(order, at: 0)
		persist()
		activityPresenter?.start(order)
		scheduleNextStep(for: order.id)
		return order
	}

	/// Moves an order to its next step.
	func advance(_ id: PlacedOrder.ID) {
		guard let index = orders.firstIndex(where: { $0.id == id }), !orders[index].isFinished else { return }
		orders[index].advance(at: .now)
		didMove(orders[index])
	}

	/// Moves every order on its way through the steps that came due, each
	/// with the date it was due: the timers don't run while the app is closed
	/// or in the background. Called when the app opens or comes back.
	func catchUp(at now: Date = .now) {
		guard autoAdvance else { return }
		for order in orders where !order.isFinished && !held.contains(order.id) {
			catchUp(order.id, at: now)
		}
	}

	private func catchUp(_ id: PlacedOrder.ID, at now: Date) {
		guard let index = orders.firstIndex(where: { $0.id == id }) else { return }
		var order = orders[index]
		while !order.isFinished, nextStepDate(of: order) <= now {
			order.advance(at: nextStepDate(of: order))
		}
		if order == orders[index] {
			scheduleNextStep(for: id)
		} else {
			orders[index] = order
			didMove(order)
		}
	}

	/// Saves an order that changed step, shows it on the Lock Screen and waits
	/// for its next step.
	private func didMove(_ order: PlacedOrder) {
		persist()
		if order.isFinished {
			activityPresenter?.end(order, immediately: false)
		} else {
			activityPresenter?.update(order)
			scheduleNextStep(for: order.id)
		}
	}

	private func nextStepDate(of order: PlacedOrder) -> Date {
		order.stepStart.addingTimeInterval(stepDuration / .seconds(1))
	}

	/// An order can be cancelled until the kitchen starts on it.
	func canCancel(_ id: PlacedOrder.ID) -> Bool {
		order(id).map { $0.status == .confirmed && !$0.isCancelled } ?? false
	}

	func cancel(_ id: PlacedOrder.ID) {
		guard canCancel(id), let index = orders.firstIndex(where: { $0.id == id }) else { return }
		orders[index].cancel()
		timers[id]?.cancel()
		timers[id] = nil
		held.remove(id)
		persist()
		activityPresenter?.end(orders[index], immediately: true)
	}

	/// Stops the clock while the person decides whether to cancel.
	func hold(_ id: PlacedOrder.ID) {
		guard canCancel(id) else { return }
		timers[id]?.cancel()
		timers[id] = nil
		held.insert(id)
	}

	/// Starts it again if the order still waits for the kitchen.
	func resume(_ id: PlacedOrder.ID, at now: Date = .now) {
		held.remove(id)
		guard canCancel(id), let index = orders.firstIndex(where: { $0.id == id }) else { return }
		orders[index].restartStep(at: now)
		persist()
		scheduleNextStep(for: id)
	}

	/// Forgets every order, when the person logs out.
	func removeAll() {
		timers.values.forEach { $0.cancel() }
		timers = [:]
		held = []
		orders.forEach { activityPresenter?.end($0, immediately: true) }
		orders = []
		store.remove()
	}

	private func scheduleNextStep(for id: PlacedOrder.ID) {
		guard autoAdvance, let order = order(id) else { return }
		let due = nextStepDate(of: order)
		// Never longer than a step, whatever the iPhone's clock says.
		let wait = min(.seconds(max(0, due.timeIntervalSinceNow)), stepDuration)
		timers[id]?.cancel()
		timers[id] = Task { [weak self] in
			try? await Task.sleep(for: wait)
			guard !Task.isCancelled else { return }
			// The step is over, even if the clock was set back meanwhile.
			self?.catchUp(id, at: max(.now, due))
		}
	}

	private func persist() {
		store.save(orders)
	}
}
