import SwiftUI

/// Shows the sign-up screen until the person has an account or chose to
/// browse, then the app.
struct RootView: View {
	@Environment(AppModel.self) private var app
	@Environment(AccountStore.self) private var accounts
	@Environment(\.scenePhase) private var scenePhase

	var body: some View {
		Group {
			if accounts.canBrowse {
				MainStack(menu: MenuViewModel(service: app.menuService, cache: app.menuCache, houseDishes: HouseMenu.dishes))
			} else {
				OnboardingView()
			}
		}
		.animation(.smooth, value: accounts.canBrowse)
		.tint(Color.brandText)
		.onChange(of: scenePhase) { _, phase in
			if phase == .active { app.tracker.catchUp() }
		}
	}
}
