import SwiftUI

/// The app as the UI tests run it: the real screens and stores, fed by a
/// recorded menu and local photos instead of the network, with order steps
/// a second apart and a payment that answers at once. It compiles every app
/// source except `RestaurantApp`, whose `@main` this replaces.
///
/// Launch arguments pick the case under test:
/// - `--uitesting-reset` starts signed out with nothing saved.
/// - `--menu-fails` makes the menu request fail, as offline.
/// - `--payment-declines` makes every payment fail.
@main
struct UITestHostApp: App {
	@State private var model: AppModel

	init() {
		let arguments = ProcessInfo.processInfo.arguments
		if arguments.contains("--uitesting-reset"), let domain = Bundle.main.bundleIdentifier {
			UserDefaults.standard.removePersistentDomain(forName: domain)
		}
		_model = State(initialValue: AppModel(
			menuService: MenuServiceImpl(session: RecordedSession(isOffline: arguments.contains("--menu-fails"))),
			menuCache: CoreDataMenuCache(context: PersistenceController(inMemory: true).container.viewContext),
			paymentService: InstantPaymentService(declines: arguments.contains("--payment-declines")),
			// A known answer: the system's comes when it comes, and the
			// order's ways to pay would change in the middle of a test.
			applePay: ApplePayAvailability(isAvailable: true),
			orderStepDuration: .seconds(1),
			// A Live Activity would bring up the system's permission prompt
			// in the middle of a test.
			activityPresenter: nil
		))
	}

	var body: some Scene {
		WindowGroup {
			RootView()
				.appEnvironment(model)
		}
	}
}
