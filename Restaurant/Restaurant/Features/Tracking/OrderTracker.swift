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
/// a demo pace; a real app would receive them from the kitchen.
@MainActor
@Observable
final class OrderTracker {
	private(set) var orders: [PlacedOrder] = []

	/// The order still on its way, if any, for the menu's banner.
	var activeOrder: PlacedOrder? { orders.first { !$0.isFinished } }

	var activityPresenter: OrderActivityPresenting?

	private let store: DefaultsStore<[PlacedOrder]>
	private let stepDuration: Duration
	private let autoAdvance: Bool
	private let now: () -> Date
	private var timers: [PlacedOrder.ID: Task<Void, Never>] = [:]

	init(
		defaults: UserDefaults = .standard,
		stepDuration: Duration = .seconds(25),
		autoAdvance: Bool = true,
		now: @escaping () -> Date = Date.init
	) {
		self.store = DefaultsStore(key: "orderHistory", defaults: defaults)
		self.stepDuration = stepDuration
		self.autoAdvance = autoAdvance
		self.now = now
		self.orders = store.load() ?? []
		orders.filter { !$0.isFinished }.forEach { scheduleNextStep(for: $0.id) }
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
			placedAt: now()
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
		orders[index].advance(at: now())
		persist()
		let order = orders[index]
		if order.isFinished {
			activityPresenter?.end(order, immediately: false)
		} else {
			activityPresenter?.update(order)
			scheduleNextStep(for: id)
		}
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
		persist()
		activityPresenter?.end(orders[index], immediately: true)
	}

	/// Stops the clock while the person decides whether to cancel.
	func hold(_ id: PlacedOrder.ID) {
		guard canCancel(id) else { return }
		timers[id]?.cancel()
		timers[id] = nil
	}

	/// Starts it again if the order still waits for the kitchen.
	func resume(_ id: PlacedOrder.ID) {
		guard canCancel(id) else { return }
		scheduleNextStep(for: id)
	}

	/// Forgets every order, when the person logs out.
	func removeAll() {
		timers.values.forEach { $0.cancel() }
		timers = [:]
		orders.forEach { activityPresenter?.end($0, immediately: true) }
		orders = []
		store.remove()
	}

	private func scheduleNextStep(for id: PlacedOrder.ID) {
		guard autoAdvance else { return }
		timers[id]?.cancel()
		timers[id] = Task { [weak self, stepDuration] in
			try? await Task.sleep(for: stepDuration)
			guard !Task.isCancelled else { return }
			self?.advance(id)
		}
	}

	private func persist() {
		store.save(orders)
	}
}
