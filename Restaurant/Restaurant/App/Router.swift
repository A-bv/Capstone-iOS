import Foundation
import Observation

/// The three tabs at the bottom of the app.
enum AppTab: Hashable, CaseIterable {
	case menu
	case order
	case profile

	var title: LocalizedStringResource {
		switch self {
		case .menu: "Menu"
		case .order: "Order"
		case .profile: "Profile"
		}
	}
}

/// Every screen a tab can push. Screens push values, and the tab's
/// navigation stack turns each value into its screen.
enum Route: Hashable {
	/// Choosing where this order goes, from the cart.
	case address
	case confirmation(PlacedOrder.ID)
	case tracking(PlacedOrder.ID)
	case rate(PlacedOrder.ID)
	case editDetails
	case paymentMethods
	case orders
	case about
	case legal(LegalPage)

	/// The title at the top of the screen, which VoiceOver also says from the
	/// tabs.
	var title: LocalizedStringResource {
		switch self {
		case .address: "Delivery address"
		case .confirmation: "Order confirmed"
		case .tracking: "Your order"
		case .rate: "How was dinner?"
		case .editDetails: "Personal details"
		case .paymentMethods: "Payment methods"
		case .orders: "Order history"
		case .about: "Little Lemon"
		case .legal(let page): page.title
		}
	}
}

/// The selected tab and each tab's navigation path, shared so a screen deep
/// in one tab can start a flow in another, such as "Order again" in the
/// profile opening the order.
@MainActor
@Observable
final class Router {
	var tab: AppTab = .menu
	/// The dish open full screen over the tabs.
	var presentedDish: MenuDish?
	private var paths: [AppTab: [Route]] = [:]

	/// The path of the selected tab.
	var path: [Route] {
		get { paths[tab] ?? [] }
		set { paths[tab] = newValue }
	}

	subscript(tab: AppTab) -> [Route] {
		get { paths[tab] ?? [] }
		set { paths[tab] = newValue }
	}

	/// The title of the page on screen in the selected tab.
	var pageTitle: String {
		String(localized: path.last?.title ?? tab.title)
	}

	/// Counts the times VoiceOver asked to go back to the page's title.
	private(set) var titleRequests = 0

	func goToTitle() {
		titleRequests += 1
	}

	/// Pushes a screen in the selected tab.
	func push(_ route: Route) {
		paths[tab, default: []].append(route)
	}

	/// Back to the menu, with every tab at its first screen.
	func popToRoot() {
		paths = [:]
		tab = .menu
		presentedDish = nil
	}

	/// The order tab at its first screen: the order being put together.
	func showOrder() {
		paths[.order] = []
		tab = .order
	}

	/// After payment the order is empty, so its confirmation takes the tab.
	func showConfirmation(for orderID: PlacedOrder.ID) {
		paths[.order] = [.confirmation(orderID)]
		tab = .order
	}

	/// Closes the last order's confirmation, which has no way back, so a new
	/// order starts on the cart. Any other screen stays open.
	func closeConfirmation() {
		if case .confirmation = paths[.order]?.last { paths[.order] = [] }
	}

	func showTracking(for orderID: PlacedOrder.ID) {
		paths[.order] = [.tracking(orderID)]
		tab = .order
	}
}
