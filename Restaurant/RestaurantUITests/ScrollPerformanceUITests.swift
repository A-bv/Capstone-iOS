import XCTest

/// Measures how smoothly the menu and the order, with five dishes in it,
/// scroll. Frame rates only mean something on a real iPhone, so the tests are
/// skipped on the simulator, and CI, which runs on simulators, never runs
/// them. Run them on a device with:
///
///     xcodebuild test -scheme Restaurant -destination 'platform=iOS,name=<iPhone>' \
///       -only-testing:RestaurantUITests/ScrollPerformanceUITests
@MainActor
final class ScrollPerformanceUITests: XCTestCase {
	func testMenuScrollsSmoothly() throws {
		#if targetEnvironment(simulator)
		throw XCTSkip("Frame rates are measured on a device.")
		#else
		let app = launch()
		let scroll = app.scrollViews.firstMatch
		XCTAssertTrue(scroll.waitForExistence(timeout: 10))
		measureScrolling(scroll)
		#endif
	}

	func testOrderScrollsSmoothly() throws {
		#if targetEnvironment(simulator)
		throw XCTSkip("Frame rates are measured on a device.")
		#else
		let app = launch()
		for name in ["Bruschetta", "Greek Salad", "Pasta", "Grilled Fish", "Lemon Dessert"] {
			let dish = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "\(name),")).firstMatch
			if !dish.waitForExistence(timeout: 3) { app.swipeUp(velocity: .slow) }
			XCTAssertTrue(dish.waitForExistence(timeout: 5), "\(name) should be on the menu")
			dish.tap()
			let add = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Add to order")).firstMatch
			XCTAssertTrue(add.waitForExistence(timeout: 5))
			add.tap()
		}
		app.tabBars.buttons["Order"].tap()
		XCTAssertTrue(app.staticTexts["Your order"].waitForExistence(timeout: 5))

		measureScrolling(app.scrollViews.firstMatch)
		#endif
	}

	/// Opens the menu as a guest, in English.
	private func launch() -> XCUIApplication {
		let app = XCUIApplication()
		app.launchArguments = ["--uitesting-reset", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
		app.launch()
		app.buttons["Just browsing"].tap()
		return app
	}

	/// Two fast swipes up and two down, five times.
	private func measureScrolling(_ scroll: XCUIElement) {
		let options = XCTMeasureOptions()
		options.iterationCount = 5
		measure(metrics: [XCTOSSignpostMetric.scrollingAndDecelerationMetric], options: options) {
			scroll.swipeUp(velocity: .fast)
			scroll.swipeUp(velocity: .fast)
			scroll.swipeDown(velocity: .fast)
			scroll.swipeDown(velocity: .fast)
		}
	}
}
