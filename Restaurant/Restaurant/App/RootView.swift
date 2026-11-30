import SwiftUI

/// Shows the sign-up screen until the person has an account or chose to
/// browse, then the app.
struct RootView: View {
	@Environment(AccountStore.self) private var accounts

	var body: some View {
		Group {
			if accounts.canBrowse {
				Home()
			} else {
				OnboardingView()
			}
		}
		.animation(.smooth, value: accounts.canBrowse)
		.tint(Color.brand)
	}
}
