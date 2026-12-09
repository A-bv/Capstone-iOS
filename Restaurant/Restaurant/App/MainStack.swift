import SwiftUI

/// The app once the person is in: three tabs, Menu, Order and Profile, each
/// with its own navigation stack. The tab bar stays on pushed screens too, as
/// in Apple's apps: hiding it made it pop back in once the slide back ended.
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
		.modifier(DishAddAccessory(dish: openDish) {
			router.path.removeLast()
		})
	}

	/// The dish whose page is on top of the selected tab. Read from the path,
	/// which changes as soon as Back is tapped, so the Add bar leaves with
	/// the page instead of after it.
	private var openDish: MenuDish? {
		if case .dish(let dish) = router.path.last { dish } else { nil }
	}

	private func stack(_ tab: AppTab, @ViewBuilder root: () -> some View) -> some View {
		@Bindable var router = router
		return NavigationStack(path: $router[tab]) {
			root()
				.navigationDestination(for: Route.self) { route in
					destination(for: route)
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

/// The open dish's Add bar in the tab bar's accessory slot, from iOS 26.1.
private struct DishAddAccessory: ViewModifier {
	let dish: MenuDish?
	let onAdded: () -> Void

	func body(content: Content) -> some View {
		if #available(iOS 26.1, *) {
			content.tabViewBottomAccessory(isEnabled: dish != nil) {
				if let dish {
					// A new bar per dish, so the count starts at 1 again.
					DishAddBar(dish: dish, placement: .tabAccessory, onAdded: onAdded)
						.id(dish.id)
				}
			}
		} else {
			content
		}
	}
}
