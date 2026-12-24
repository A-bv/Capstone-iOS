import SwiftUI

@main
struct RestaurantApp: App {
	@State private var model = AppModel()

	var body: some Scene {
		WindowGroup {
			RootView()
				.appEnvironment(model)
		}
	}
}
