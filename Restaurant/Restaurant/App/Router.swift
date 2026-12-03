import Foundation
import Observation

/// The three tabs at the bottom of the app.
enum AppTab: Hashable {
	case menu
	case order
	case profile
}

/// Every screen a tab can push. Screens push values, and the tab's
/// navigation stack turns each value into its screen.
enum Route: Hashable {
	case dish(MenuDish)
	/// Choosing where this order goes, from the cart.
	case address
	/// The saved addresses, from the profile.
	case addresses
	case confirmation(PlacedOrder.ID)
	case tracking(PlacedOrder.ID)
	case rate(PlacedOrder.ID)
	case editDetails
	case paymentMethods
	case orders
	case about
	case legal(LegalPage)
}

/// The selected tab and each tab's navigation path, shared so a screen deep
/// in one tab can start a flow in another, such as "Order again" in the
/// profile opening the order.
@MainActor
@Observable
final class Router {
	var tab: AppTab = .menu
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

	/// Pushes a screen in the selected tab.
	func push(_ route: Route) {
		paths[tab, default: []].append(route)
	}

	/// Back to the menu, with every tab at its first screen.
	func popToRoot() {
		paths = [:]
		tab = .menu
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

	func showTracking(for orderID: PlacedOrder.ID) {
		paths[.order] = [.tracking(orderID)]
		tab = .order
	}
}
