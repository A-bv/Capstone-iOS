import SwiftUI

/// The app once the person is in: one navigation stack rooted on the menu,
/// with no tab bar. Every screen is reached by pushing a `Route`.
struct MainStack: View {
	@Environment(AppModel.self) private var app
	@Environment(Router.self) private var router
	@State private var menu: MenuViewModel

	init(menu: MenuViewModel) {
		_menu = State(initialValue: menu)
	}

	var body: some View {
		@Bindable var router = router
		NavigationStack(path: $router.path) {
			MenuView(viewModel: menu)
				.navigationDestination(for: Route.self) { route in
					destination(for: route)
				}
		}
	}

	@ViewBuilder
	private func destination(for route: Route) -> some View {
		switch route {
		case .dish(let dish):
			DishDetailView(dish: dish, pairings: menu.pairings(for: dish))
		case .cart:
			CartView(checkout: CheckoutViewModel(
				order: app.order,
				addresses: app.addresses,
				accounts: app.account,
				tracker: app.tracker,
				payment: app.paymentService,
				router: app.router
			))
		case .address:
			AddressView()
		case .addresses:
			AddressView(purpose: .manage)
		case .profile:
			ProfileView()
		case .editDetails:
			EditDetailsView(account: app.account.account)
		case .orders:
			OrdersView()
		case .paymentMethods, .about:
			ContentUnavailableView("Coming soon", systemImage: "hourglass")
		case .legal(let page):
			LegalView(page: page)
		case .confirmation(let id):
			ConfirmationView(orderID: id)
		case .tracking(let id):
			TrackingView(orderID: id)
		case .rate(let id):
			RateView(orderID: id)
		}
	}
}
