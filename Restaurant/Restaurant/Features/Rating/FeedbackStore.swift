import Foundation
import Observation

/// What the customer thought of an order, from one to five lemons.
struct Feedback: Codable, Hashable {
	enum Highlight: String, Codable, CaseIterable, Identifiable {
		case taste
		case portions
		case stillWarm
		case packaging
		case delivery

		var id: Self { self }

		var title: String {
			switch self {
			case .taste: String(localized: "Taste")
			case .portions: String(localized: "Portions")
			case .stillWarm: String(localized: "Still warm")
			case .packaging: String(localized: "Packaging")
			case .delivery: String(localized: "Delivery")
			}
		}
	}

	let orderID: PlacedOrder.ID
	let rating: Int
	let highlights: Set<Highlight>
	let note: String
	let date: Date
}

/// Keeps the feedback on the device until there is a restaurant server to
/// send it to.
@MainActor
@Observable
final class FeedbackStore {
	private(set) var entries: [Feedback] = []
	private let store: DefaultsStorage<[Feedback]>

	init(defaults: UserDefaults = .standard) {
		store = DefaultsStorage(key: "feedback", defaults: defaults)
		entries = store.load() ?? []
	}

	func hasFeedback(for orderID: PlacedOrder.ID) -> Bool {
		entries.contains { $0.orderID == orderID }
	}

	func submit(_ feedback: Feedback) {
		guard (1...5).contains(feedback.rating) else { return }
		entries.removeAll { $0.orderID == feedback.orderID }
		entries.append(feedback)
		store.save(entries)
	}

	func removeAll() {
		entries = []
		store.remove()
	}
}
