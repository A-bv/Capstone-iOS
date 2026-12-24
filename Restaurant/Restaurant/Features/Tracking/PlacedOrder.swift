import Foundation

/// Where a paid order stands. The same four steps drive the tracking screen,
/// the Live Activity and the Dynamic Island.
enum OrderStatus: Int, Codable, CaseIterable, Comparable {
	case confirmed
	case preparing
	case onTheWay
	case delivered

	static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }

	var next: OrderStatus? { OrderStatus(rawValue: rawValue + 1) }

	/// The step's name, which differs when the customer picks the order up.
	func title(for fulfillment: Fulfillment) -> String {
		switch (self, fulfillment) {
		case (.confirmed, _): String(localized: "Order confirmed")
		case (.preparing, _): String(localized: "Prepared in the kitchen")
		case (.onTheWay, .delivery): String(localized: "On the way")
		case (.onTheWay, .pickup): String(localized: "Ready to collect")
		case (.delivered, .delivery): String(localized: "Delivered")
		case (.delivered, .pickup): String(localized: "Picked up")
		}
	}
}

/// An order once it's paid: what was ordered, what it cost, where it goes and
/// how far along it is.
struct PlacedOrder: Identifiable, Codable, Hashable {
	let id: UUID
	let number: Int
	let lines: [OrderLine]
	let pricing: OrderPricing
	let fulfillment: Fulfillment
	let address: String?
	/// What the customer asked of the kitchen, such as an allergy. None on
	/// orders saved by earlier versions.
	let kitchenNote: String?
	let paymentMethod: PaymentMethod
	let placedAt: Date
	private(set) var status: OrderStatus
	private(set) var statusDates: [OrderStatus: Date]
	private(set) var isCancelled = false
	/// When the current step started again, after the person thought about
	/// cancelling. None otherwise.
	private(set) var stepRestartedAt: Date?

	/// Example timings for this demo, from payment to the door or the counter.
	enum Estimate {
		static let delivery: TimeInterval = 30 * 60
		static let pickup: TimeInterval = 20 * 60
	}

	init(number: Int, lines: [OrderLine], pricing: OrderPricing, fulfillment: Fulfillment, address: String?, kitchenNote: String? = nil, paymentMethod: PaymentMethod, placedAt: Date) {
		self.id = UUID()
		self.number = number
		self.lines = lines
		self.pricing = pricing
		self.fulfillment = fulfillment
		self.address = address
		self.kitchenNote = kitchenNote
		self.paymentMethod = paymentMethod
		self.placedAt = placedAt
		self.status = .confirmed
		self.statusDates = [.confirmed: placedAt]
	}

	var itemCount: Int { lines.reduce(0) { $0 + $1.quantity } }

	/// When the order should arrive, or be ready at the counter.
	var estimatedArrival: Date {
		placedAt.addingTimeInterval(fulfillment == .delivery ? Estimate.delivery : Estimate.pickup)
	}

	/// When a pickup got to the counter, while it waits there.
	var readySince: Date? {
		fulfillment == .pickup && status == .onTheWay ? date(of: .onTheWay) : nil
	}

	var isFinished: Bool { status == .delivered || isCancelled }

	/// "Bruschetta and Pasta", for the Live Activity and the receipts list.
	var dishSummary: String {
		lines.map(\.dish.title).formatted(.list(type: .and))
	}

	mutating func advance(at date: Date) {
		guard !isFinished, let next = status.next else { return }
		status = next
		statusDates[next] = date
		stepRestartedAt = nil
	}

	/// The current step lasts from `date`, though it keeps its own date.
	mutating func restartStep(at date: Date) {
		stepRestartedAt = date
	}

	/// When the current step started counting.
	var stepStart: Date { stepRestartedAt ?? date(of: status) ?? placedAt }

	mutating func cancel() {
		guard status == .confirmed else { return }
		isCancelled = true
	}

	/// How far along the order is, in one sentence: "Step 3 of 4, On the way,
	/// In progress".
	var progress: String {
		if isCancelled { return String(localized: "Order cancelled") }
		return [
			String(localized: "Step \(status.rawValue + 1) of \(OrderStatus.allCases.count)"),
			status.title(for: fulfillment),
			isFinished ? String(localized: "Completed") : String(localized: "In progress"),
		].joined(separator: ", ")
	}

	/// What to tell someone who last knew the order as `before`, if anything.
	func news(since before: PlacedOrder) -> String? {
		if isCancelled != before.isCancelled { return String(localized: "Order cancelled") }
		guard status != before.status else { return nil }
		// The step's name says "prepared", which alone sounds ready.
		return status == .preparing ? String(localized: "Your dishes are being prepared.") : status.title(for: fulfillment)
	}

	func date(of status: OrderStatus) -> Date? { statusDates[status] }
}
