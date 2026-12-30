import SwiftUI

/// The app once the person is in: three tabs, Menu, Order and Profile, each
/// with its own navigation stack. The tab bar stays on pushed screens too, as
/// in Apple's apps: hiding it made it pop back in once the slide back ended.
/// A dish opens full screen over all of it, so its Add bar is the only bar.
struct MainStack: View {
	@Environment(AppModel.self) private var app
	@Environment(Router.self) private var router
	@Environment(OrderStore.self) private var order
	@Environment(TrackingStore.self) private var tracker
	@Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn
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
		.background {
			if isVoiceOverOn { VoiceOverTabBar(router: router, order: order) }
		}
		.onChange(of: Place(tab: router.tab, path: router.path)) { old, new in
			sayTitle(from: old, to: new)
		}
		.onChange(of: tracker.orders) { old, new in
			sayNews(from: old, to: new)
		}
		.fullScreenCover(item: $router.presentedDish) { dish in
			NavigationStack { DishDetailView(dish: dish) }
		}
	}

	/// A screen that opens says its title. So does the page of a tab just
	/// opened, once it shows; a page gone back to is only announced, so
	/// VoiceOver keeps its place in it.
	private func sayTitle(from old: Place, to new: Place) {
		if new.tab != old.tab {
			Task {
				try? await Task.sleep(for: .milliseconds(700))
				router.goToTitle()
			}
		} else if new.path.count < old.path.count {
			VoiceOver.announce(String(localized: "You are on the page \(router.pageTitle)."), after: .seconds(1))
		}
	}

	/// The steps move on by themselves, whatever screen VoiceOver is on.
	private func sayNews(from old: [PlacedOrder], to new: [PlacedOrder]) {
		for order in new {
			guard let before = old.first(where: { $0.id == order.id }), let news = order.news(since: before) else { continue }
			VoiceOver.announce(news, waitsForSpeech: true)
		}
	}

	private struct Place: Equatable {
		let tab: AppTab
		let path: [Route]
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
