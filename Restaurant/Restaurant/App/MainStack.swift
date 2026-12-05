import SwiftUI

/// The app once the person is in: three tabs, Menu, Order and Profile, each
/// with its own navigation stack. Screens pushed inside a tab hide the tab
/// bar, so their own action bar has the bottom of the screen to itself.
struct MainStack: View {
	@Environment(AppModel.self) private var app
	@Environment(Router.self) private var router
	@Environment(OrderStore.self) private var order
	@State private var menu: MenuViewModel

	init(menu: MenuViewModel) {
		_menu = State(initialValue: menu)
		// SwiftUI has no modifier for a tab badge's color; without this the
		// item count is the system red, which reads as an error.
		let appearance = UITabBarAppearance()
		for layout in [appearance.stackedLayoutAppearance, appearance.inlineLayoutAppearance, appearance.compactInlineLayoutAppearance] {
			layout.normal.badgeBackgroundColor = UIColor(Color.brand)
			layout.selected.badgeBackgroundColor = UIColor(Color.brand)
		}
		UITabBar.appearance().standardAppearance = appearance
		UITabBar.appearance().scrollEdgeAppearance = appearance
	}

	var body: some View {
		@Bindable var router = router
		TabView(selection: $router.tab) {
			stack(.menu) { MenuView(viewModel: menu) }
				.tabItem { Label("Menu", systemImage: "fork.knife") }
				.tag(AppTab.menu)

			stack(.order) {
				CartView(checkout: CheckoutViewModel(
					order: app.order,
					addresses: app.addresses,
					accounts: app.account,
					tracker: app.tracker,
					payment: app.paymentService,
					router: app.router,
					applePay: app.applePay
				))
			}
			.tabItem { Label("Order", systemImage: "bag") }
			.badge(order.itemCount)
			.tag(AppTab.order)

			stack(.profile) { ProfileView() }
				.tabItem { Label("Profile", systemImage: "person") }
				.tag(AppTab.profile)
		}
		.sensoryFeedback(.selection, trigger: router.tab)
	}

	private func stack(_ tab: AppTab, @ViewBuilder root: () -> some View) -> some View {
		@Bindable var router = router
		return NavigationStack(path: $router[tab]) {
			root()
				.navigationDestination(for: Route.self) { route in
					destination(for: route)
						.toolbar(.hidden, for: .tabBar)
				}
		}
	}

	@ViewBuilder
	private func destination(for route: Route) -> some View {
		switch route {
		case .dish(let dish):
			DishDetailView(dish: dish)
		case .address:
			AddressView()
		case .addresses:
			AddressView(purpose: .manage)
		case .editDetails:
			EditDetailsView(account: app.account.account)
		case .paymentMethods:
			PaymentMethodsView()
		case .orders:
			OrdersView()
		case .about:
			AboutView()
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
