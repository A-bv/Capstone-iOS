import XCTest

/// Measures how smoothly the order scrolls with five dishes in it. Frame rates
/// only mean something on a real iPhone, so the test is skipped on the
/// simulator, and CI, which runs on simulators, never runs it. Run it on a
/// device with:
///
///     xcodebuild test -scheme Restaurant -destination 'platform=iOS,name=<iPhone>' \
///       -only-testing:RestaurantUITests/ScrollPerformanceUITests
@MainActor
final class ScrollPerformanceUITests: XCTestCase {
	func testOrderScrollsSmoothly() throws {
		#if targetEnvironment(simulator)
		throw XCTSkip("Frame rates are measured on a device.")
		#else
		let app = XCUIApplication()
		app.launchArguments = ["--uitesting-reset", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
		app.launch()
		app.buttons["Just browsing"].tap()
		for name in ["Bruschetta", "Greek Salad", "Pasta", "Grilled Fish", "Lemon Dessert"] {
			let add = app.buttons["Add \(name) to your order"]
			if !add.waitForExistence(timeout: 3) { app.swipeUp(velocity: .slow) }
			XCTAssertTrue(add.waitForExistence(timeout: 5), "\(name) should be on the menu")
			add.tap()
		}
		app.tabBars.buttons["Order"].tap()
		XCTAssertTrue(app.staticTexts["Your order"].waitForExistence(timeout: 5))

		let scroll = app.scrollViews.firstMatch
		let options = XCTMeasureOptions()
		options.iterationCount = 5
		measure(metrics: [XCTOSSignpostMetric.scrollingAndDecelerationMetric], options: options) {
			scroll.swipeUp(velocity: .fast)
			scroll.swipeUp(velocity: .fast)
			scroll.swipeDown(velocity: .fast)
			scroll.swipeDown(velocity: .fast)
		}
		#endif
	}
}
