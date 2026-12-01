import Foundation
import Observation

/// Every screen the menu can open. Screens push values, and the menu's
/// navigation stack turns each value into its screen.
enum Route: Hashable {
	case dish(MenuDish)
	case cart
	/// Choosing where this order goes, from the cart.
	case address
	/// The saved addresses, from the profile.
	case addresses
	case confirmation(PlacedOrder.ID)
	case tracking(PlacedOrder.ID)
	case rate(PlacedOrder.ID)
	case profile
	case editDetails
	case paymentMethods
	case orders
	case about
	case legal(LegalPage)
}

/// The navigation path, shared so a screen deep in the stack can start a new
/// flow, such as going from the cart straight to the confirmation.
@MainActor
@Observable
final class Router {
	var path: [Route] = []

	func push(_ route: Route) {
		path.append(route)
	}

	func popToRoot() {
		path.removeAll()
	}

	/// After payment the cart is gone, so the confirmation replaces the stack.
	func showConfirmation(for orderID: PlacedOrder.ID) {
		path = [.confirmation(orderID)]
	}

	func showTracking(for orderID: PlacedOrder.ID) {
		path = [.tracking(orderID)]
	}
}
