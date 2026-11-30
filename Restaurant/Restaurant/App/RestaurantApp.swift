import SwiftUI

@main
struct RestaurantApp: App {
	@State private var model: AppModel

	init() {
		// UI tests pass this flag to start from a clean, logged-out state.
		if ProcessInfo.processInfo.arguments.contains("--uitesting-reset"), let domain = Bundle.main.bundleIdentifier {
			UserDefaults.standard.removePersistentDomain(forName: domain)
		}
		_model = State(initialValue: AppModel())
	}

	var body: some Scene {
		WindowGroup {
			RootView()
				.appEnvironment(model)
		}
	}
}
