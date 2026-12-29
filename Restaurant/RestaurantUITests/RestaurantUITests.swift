import UIKit
import XCTest

@MainActor
final class RestaurantUITests: XCTestCase {

	override func setUp() {
		continueAfterFailure = false
	}

	// These tests run RestaurantUITestHost: the app's screens on a recorded
	// menu with bundled photos, order steps a second apart and an instant
	// payment, so they need no network and don't wait on timers.

	/// Registers a new account, then walks onboarding → menu → profile.
	func testOnboardingToMenuAndProfile() throws {
		let app = launch()

		// Onboarding is shown first: Sign in with Apple, or a name and an email.
		XCTAssertTrue(app.staticTexts["Get started"].waitForExistence(timeout: 10))
		try auditAccessibility(app, hasTextOutOfReach: true)
		XCTAssertFalse(app.buttons["Continue"].isEnabled, "Continue waits for a valid email")

		signUp(app)

		// Signing up opens the menu, with the tab bar under it.
		let profile = app.tabBars.buttons["Profile"]
		XCTAssertTrue(profile.waitForExistence(timeout: 10))
		try auditAccessibility(app, hasTextOutOfReach: true)

		// The profile shows the account we just created.
		profile.tap()
		XCTAssertTrue(element(app, labelledLike: "jane@example.com").waitForExistence(timeout: 5))
		try auditAccessibility(app)
	}

	/// A guest adds a dish, picks it up, signs in at payment, follows the
	/// order to the counter and rates it.
	func testGuestPaysForAPickupOrderAndRatesIt() throws {
		let app = launch()
		app.buttons["Just browsing"].tap()
		try addBruschettaAndOpenTheCart(app)

		element(app, labelled: "Pickup").tap()
		element(app, labelledLike: "Visa").tap()

		// A guest signs in before paying.
		app.buttons["Order, sign in"].tap()
		XCTAssertTrue(app.staticTexts["Sign in to order"].waitForExistence(timeout: 5))
		try auditAccessibility(app, hasTextOutOfReach: true)
		fillContact(app)
		app.buttons["Continue"].tap()

		// $10.00 and 10% taxes: no delivery fee and no tip for a pickup.
		let pay = app.buttons["Pay $11.00"]
		XCTAssertTrue(pay.waitForExistence(timeout: 5))
		// Tab leaves the note instead of being typed in it.
		let note = element(app, labelledLike: "Note for the kitchen")
		type("Nut allergy\t", into: note)
		XCTAssertEqual(note.value as? String, "Nut allergy")
		XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5), "Tab leaves the note")
		pay.tap()

		XCTAssertTrue(element(app, labelledLike: "Order confirmed, Ready to collect around").waitForExistence(timeout: 5))
		try auditAccessibility(app)
		app.buttons["Track your order"].tap()

		let rate = app.buttons["Rate your order"]
		XCTAssertTrue(rate.waitForExistence(timeout: 10), "The order reaches the counter in a few seconds")
		XCTAssertTrue(element(app, labelledLike: "Nut allergy").exists, "The order keeps its note for the kitchen")
		try auditAccessibility(app)
		try auditSheet(openedBy: app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Paid with")).firstMatch, in: app)
		try auditSheet(openedBy: app.buttons["Get help with this order"], in: app)
		rate.tap()

		let fifthLemon = app.buttons["5 out of 5 lemons"]
		XCTAssertTrue(fifthLemon.waitForExistence(timeout: 5))
		XCTAssertFalse(app.buttons["Send feedback"].isEnabled, "Feedback needs a rating")
		fifthLemon.tap()
		XCTAssertTrue(fifthLemon.isSelected)
		try auditAccessibility(app)
		app.buttons["Send feedback"].tap()

		XCTAssertTrue(app.staticTexts["Enjoy your meal, and thanks for your rating!"].waitForExistence(timeout: 5))
		XCTAssertFalse(app.buttons["Rate your order"].exists)
	}

	/// The empty order and every screen of the profile pass the audit.
	func testProfileScreensPassTheAudit() throws {
		let app = launch()
		signUp(app)
		let orderTab = app.tabBars.buttons["Order"]
		XCTAssertTrue(orderTab.waitForExistence(timeout: 10))
		orderTab.tap()
		XCTAssertTrue(app.staticTexts["Your order is empty"].waitForExistence(timeout: 5))
		try auditAccessibility(app)

		app.tabBars.buttons["Profile"].tap()
		for row in ["jane@example.com", "Payment methods", "Order history", "About Little Lemon"] {
			let button = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", row)).firstMatch
			XCTAssertTrue(button.waitForExistence(timeout: 5), row)
			button.tap()
			try auditAccessibility(app)
			app.navigationBars.buttons.firstMatch.tap()
		}
	}

	/// Delivery can't be paid until there's an address, which is added from
	/// the cart.
	func testDeliveryAsksForAnAddressFirst() throws {
		let app = launch()
		signUp(app)
		try addBruschettaAndOpenTheCart(app)

		// With no address saved yet, the form opens straight away.
		app.buttons["Order, add an address"].tap()
		XCTAssertTrue(app.staticTexts["New address"].waitForExistence(timeout: 5))
		try auditAccessibility(app)
		// Return moves from the street to the postal code, then to the city.
		type("742 Lemon Grove Ave\n", into: field(app, "Number and street"))
		typeIntoFocused("60601\n", field: field(app, "Postal code"))
		typeIntoFocused("Chicago", field: field(app, "City"))
		app.buttons["Save address"].tap()

		XCTAssertTrue(element(app, labelledLike: "742 Lemon Grove Ave").waitForExistence(timeout: 5))
		XCTAssertFalse(app.buttons["Order, add an address"].exists, "The cart can now be paid")
	}

	/// Offline on first launch, the menu says so and offers to try again.
	func testOfflineMenuOffersToTryAgain() throws {
		let app = launch(["--menu-fails"])
		app.buttons["Just browsing"].tap()

		XCTAssertTrue(app.staticTexts["Menu unavailable"].waitForExistence(timeout: 10))
		XCTAssertTrue(app.buttons["Try again"].exists)
		try auditAccessibility(app)
	}

	/// A declined payment says so and keeps the order to try again.
	func testDeclinedPaymentKeepsTheOrder() throws {
		let app = launch(["--payment-declines"])
		signUp(app)
		try addBruschettaAndOpenTheCart(app)
		element(app, labelled: "Pickup").tap()
		element(app, labelledLike: "Visa").tap()
		app.buttons["Pay $11.00"].tap()

		let alert = app.alerts["The payment didn't go through. Nothing was charged; try again or choose another way to pay."]
		XCTAssertTrue(alert.waitForExistence(timeout: 5))
		alert.buttons["OK"].tap()

		XCTAssertTrue(app.staticTexts["Your order"].exists)
		XCTAssertTrue(app.buttons["Pay $11.00"].exists, "The order is still there to pay")
	}

	/// At the largest accessibility text size, a guest can still add a dish,
	/// choose pickup and reach the button that leads to payment. The audit
	/// can't check this (see `auditAccessibility`), so the test does.
	func testLargestTextSizeKeepsTheOrderReachable() throws {
		let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
		let signIn = orderAsAGuest(app)
		XCTAssertGreaterThan(signIn.frame.height, 53, "The button grows with its text")
		assertTextFitsTheScreen(app)

		// The sign-in sheet is sized to its content, so it must grow with it.
		signIn.tap()
		let email = field(app, "Email")
		reveal(email, in: app)
		XCTAssertTrue(email.isHittable, "The email field is on screen, not under the sheet's edge")
		assertTextFitsTheScreen(app)
	}

	/// With the iPhone on its side, where height is short, a guest can still
	/// order, and turning it back keeps the page and the order.
	func testOrderingWithTheIPhoneOnItsSide() throws {
		XCUIDevice.shared.orientation = .landscapeLeft
		addTeardownBlock { @MainActor in XCUIDevice.shared.orientation = .portrait }
		let app = launch()
		let signIn = orderAsAGuest(app)
		XCTAssertGreaterThan(app.frame.width, app.frame.height, "The app turns with the iPhone")
		assertTextFitsTheScreen(app)
		// The scrolled page stops anywhere, and the audit can report a line
		// cut by the top of the screen as out of VoiceOver's reach: moving
		// the page by less than a point makes the finding come and go. The
		// same page is checked upright, without letting any text off.
		try auditAccessibility(app, hasTextOutOfReach: true)

		XCUIDevice.shared.orientation = .portrait
		XCTAssertTrue(signIn.waitForExistence(timeout: 5))
		XCTAssertTrue(signIn.isHittable)
		XCTAssertLessThan(app.frame.width, app.frame.height)
	}

	/// Fails on any text, button or field on screen that runs past its
	/// edges: the clipping the audit's own check can't see in SwiftUI. The
	/// bars that scroll sideways at these sizes (`sidewaysBar`) may.
	private func assertTextFitsTheScreen(_ app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
		let screen = app.frame.insetBy(dx: -1, dy: 0)
		let sidewaysBars = app.scrollViews.matching(identifier: "sidewaysBar").allElementsBoundByIndex.map(\.frame)
		for type in [XCUIElement.ElementType.staticText, .button, .textField] {
			for element in app.descendants(matching: type).allElementsBoundByIndex where element.isHittable {
				let frame = element.frame
				if sidewaysBars.contains(where: { $0.intersects(frame) }) { continue }
				XCTAssertTrue(frame.minX >= screen.minX && frame.maxX <= screen.maxX,
					"\"\(element.label)\" runs past the screen's edge: \(frame)", file: file, line: line)
			}
		}
	}

	// MARK: - Steps

	/// Adds a dish and chooses pickup, scrolling to each step, and returns the
	/// button that leads to payment.
	private func orderAsAGuest(_ app: XCUIApplication) -> XCUIElement {
		let browse = app.buttons["Just browsing"]
		reveal(browse, in: app)
		browse.tap()

		let dish = app.buttons["Bruschetta, $10.00"]
		reveal(dish, in: app)
		dish.tap()
		let add = addButton(app)
		reveal(add, in: app)
		add.tap()
		openTheCart(app)

		let pickup = element(app, labelled: "Pickup")
		reveal(pickup, in: app)
		pickup.tap()
		XCTAssertTrue(pickup.isSelected, "Pickup is chosen")
		let signIn = app.buttons["Order, sign in"]
		reveal(signIn, in: app)
		return signIn
	}

	/// Scrolls up until the element is on screen and can be tapped.
	private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
		XCTAssertTrue(element.waitForExistence(timeout: 10), "\(element) exists")
		// Not `swipeUp`: with the iPhone on its side it starts on the tab bar.
		let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
		// Shorter steps there too: a long one takes the element from under the
		// bar at the bottom to under the one at the top.
		let isOnItsSide = app.frame.width > app.frame.height
		let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: isOnItsSide ? 0.4 : 0.2))
		for _ in 0..<(isOnItsSide ? 24 : 12) where !element.isHittable {
			start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .default, thenHoldForDuration: 0.1)
		}
		XCTAssertTrue(element.isHittable, "\(element) can be reached")
	}

	/// Starts signed out, in English, whatever the simulator's settings.
	private func launch(_ arguments: [String] = []) -> XCUIApplication {
		let app = XCUIApplication()
		app.launchArguments = ["--uitesting-reset", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"] + arguments
		app.launch()
		return app
	}

	private func signUp(_ app: XCUIApplication) {
		XCTAssertTrue(app.staticTexts["Get started"].waitForExistence(timeout: 10))
		fillContact(app)
		let signUp = app.buttons["Continue"]
		// Waited for, not read at once: on a slow machine the form takes a
		// moment to see the last typed digit.
		let enabled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isEnabled == true"), object: signUp)
		XCTAssertEqual(XCTWaiter.wait(for: [enabled], timeout: 10), .completed, "Continue should enable once the form is valid")
		signUp.tap()
	}

	private func fillContact(_ app: XCUIApplication) {
		type("jane@example.com", into: field(app, "Email"))
	}

	/// Taps the field and waits for it to take the keyboard before typing.
	/// On a busy CI machine the keyboard can take most of a minute to answer
	/// the first tap, and sometimes never does, so the tap is tried again.
	private func type(_ text: String, into field: XCUIElement) {
		XCTAssertTrue(field.waitForExistence(timeout: 10))
		var isFocused = false
		for _ in 0..<3 where !isFocused {
			field.tap()
			isFocused = waitForFocus(on: field)
		}
		XCTAssertTrue(isFocused, "\(field.label) should have the keyboard")
		field.typeText(text)
	}

	/// Waits for a field that's getting focus from Return, then types into
	/// it. No tap here: the keyboard can cover the field.
	private func typeIntoFocused(_ text: String, field: XCUIElement) {
		XCTAssertTrue(waitForFocus(on: field, timeout: 30), "\(field.label) should have the keyboard")
		field.typeText(text)
	}

	private func waitForFocus(on field: XCUIElement, timeout: TimeInterval = 15) -> Bool {
		let focused = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hasKeyboardFocus == true"), object: field)
		return XCTWaiter.wait(for: [focused], timeout: timeout) == .completed
	}

	/// Opens a sheet of the tracking screen, audits it and closes it.
	private func auditSheet(openedBy button: XCUIElement, in app: XCUIApplication) throws {
		reveal(button, in: app)
		button.tap()
		let done = app.buttons["Done"]
		XCTAssertTrue(done.waitForExistence(timeout: 5))
		try auditAccessibility(app, hasTextOutOfReach: true)
		done.tap()
		XCTAssertTrue(done.waitForNonExistence(timeout: 5))
	}

	private func addBruschettaAndOpenTheCart(_ app: XCUIApplication) throws {
		let dish = app.buttons["Bruschetta, $10.00"]
		XCTAssertTrue(dish.waitForExistence(timeout: 10))
		dish.tap()
		let add = addButton(app)
		XCTAssertTrue(add.waitForExistence(timeout: 5))
		try auditAccessibility(app)
		add.tap()
		openTheCart(app)
		XCTAssertTrue(app.staticTexts["Your order"].waitForExistence(timeout: 5))
		try auditAccessibility(app)
	}

	/// From a dish's page that is closing: the tab bar can't be tapped before.
	private func openTheCart(_ app: XCUIApplication) {
		XCTAssertTrue(addButton(app).waitForNonExistence(timeout: 5))
		app.tabBars.buttons["Order"].tap()
	}

	/// The dish page's Add button, which reads its price: "Add, $10.00, to your order".
	private func addButton(_ app: XCUIApplication) -> XCUIElement {
		app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Add, ")).firstMatch
	}

	/// A text field by its name: a required one is read "Email, Required".
	private func field(_ app: XCUIApplication, _ name: String) -> XCUIElement {
		app.textFields.matching(NSPredicate(format: "label == %@ OR label BEGINSWITH %@", name, name + ",")).firstMatch
	}

	private func element(_ app: XCUIApplication, labelled label: String) -> XCUIElement {
		app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch
	}

	private func element(_ app: XCUIApplication, labelledLike text: String) -> XCUIElement {
		app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
	}

	/// Runs a full accessibility audit, ignoring four known false positives
	/// and, with `hasTextOutOfReach`, text kept from VoiceOver on purpose or
	/// cut by the top of a scrolled page.
	/// Every other finding, on every element, still fails the test.
	/// - The human-readable heuristic (`sufficientElementDescription`) flags an
	///   email address, and a price alone such as "$10.00", because they hold
	///   no word, yet VoiceOver reads both well.
	/// - The Dynamic Type and clipped-text checks read UIKit's
	///   `adjustsFontForContentSizeCategory`, which SwiftUI leaves off for a
	///   custom font even when it's tied to a text style, as every font here
	///   is; so they flag text at random, a price here, a caption there. The
	///   text does grow and wrap: every screen was checked by hand at the
	///   largest accessibility size, which is how the menu's single column,
	///   the scrolling course bar and the stacked sign-up links came about,
	///   and `testLargestTextSizeKeepsTheOrderReachable` checks at that size
	///   that the order flow and the sign-in sheet stay on screen and no text
	///   runs past an edge. Only text, buttons and fields are let off; the
	///   same finding on any other element fails.
	/// - The contrast check fails the profile's "THE RESTAURANT" caption, whose
	///   rendered pixels measure 5.2:1, while passing "ACCOUNT" in the same
	///   style above it. A contrast finding is ignored only when the element's
	///   own screenshot measures at least 4.5:1, WCAG AA for small text; text
	///   that really is too light, such as a faded-out title, still fails.
	/// - The contrast check also measures text that isn't on screen: below the
	///   fold of a long screen, or partly under the floating order pill. Its
	///   screenshot shows the pill or nothing, so a contrast finding on an
	///   element that can't be hit, or that overlaps the pill or the fade
	///   above it, or that has scrolled under the bar at the top, is
	///   ignored; the same text is audited where it's visible.
	private func auditAccessibility(_ app: XCUIApplication, hasTextOutOfReach: Bool = false) throws {
		// Let pushes and springs finish: text caught mid-fade measures faint.
		_ = XCTWaiter.wait(for: [XCTestExpectation(description: "Animations settle")], timeout: 1)
		// Each bar's frame, raised by the fade the app draws above it
		// (`bottomBarBackdrop`), where text scrolling under it fades out.
		// The tab bar counts too: the menu and the profile fade out behind
		// it, across the screen's width.
		let actionBars = app.descendants(matching: .any).matching(identifier: "floatingBar").allElementsBoundByIndex.map(\.frame)
		let tabBars = app.tabBars.allElementsBoundByIndex.filter(\.exists).map {
			CGRect(x: 0, y: $0.frame.minY, width: app.frame.width, height: app.frame.maxY - $0.frame.minY)
		}
		// A bar's own text and buttons are on screen, and still measured.
		let barContents = actionBars.map { $0.insetBy(dx: -1, dy: -1) }
		let floatingBars = (actionBars + tabBars).map {
			$0.insetBy(dx: 0, dy: -40).offsetBy(dx: 0, dy: 8)
		}
		// iOS blurs what scrolls under the bar at the top.
		let topBars = app.navigationBars.allElementsBoundByIndex.filter(\.exists).map(\.frame)
		// The checks go from cheap to costly and stop at the first that lets a
		// finding off: an audit has a time limit, and on a slow CI machine
		// the element queries and screenshots of every contrast finding ran
		// past it.
		let isLetOff = { (issue: XCUIAccessibilityAuditIssue) -> Bool in
			// Text VoiceOver is kept from on purpose: the logo and the small
			// "Mediterranean · Chicago" over a photo, and the screen behind a
			// sheet that covers half of it. The audit gives no element for
			// them.
			if issue.auditType == .elementDetection { return hasTextOutOfReach && issue.element == nil }
			if issue.auditType == .sufficientElementDescription {
				guard let label = issue.element?.label else { return false }
				return label.contains("@") || label.wholeMatch(of: /\$[\d.,]+/) != nil
			}
			if [.dynamicType, .textClipped].contains(issue.auditType) {
				// Only text can carry this false positive; anything else still fails.
				return [.staticText, .button, .textField].contains(issue.element?.elementType)
			}
			guard issue.auditType == .contrast else { return false }
			// The menu lays out every course, so rows beyond the screen
			// exist too. The audit can report one it cannot tie to an
			// element; with nothing to look at, its contrast can't be
			// measured, and it is seen again once scrolled into view.
			guard let element = issue.element else { return true }
			// The audit names the element by its label, and a label can be
			// on screen twice ("2 dishes" under two courses), so the one it
			// means may be any of them.
			let isOutOfSight = { (candidate: XCUIElement) in
				!candidate.isHittable || (floatingBars.contains { $0.intersects(candidate.frame) }
					&& !barContents.contains { $0.contains(candidate.frame) })
			}
			if isOutOfSight(element) { return true }
			if topBars.contains(where: { $0.intersects(element.frame) }),
			   !app.navigationBars.descendants(matching: element.elementType)
				.matching(NSPredicate(format: "label == %@", element.label)).firstMatch.exists { return true }
			let sameLabel = app.descendants(matching: element.elementType)
				.matching(NSPredicate(format: "label == %@", element.label))
				.allElementsBoundByIndex
			if sameLabel.contains(where: isOutOfSight) { return true }
			return Self.renderedContrast(of: element.screenshot().image) >= 4.5
		}
		// One check at a time: each audit has 15 seconds, and all the checks
		// together ran past that on a slow CI machine.
		let checks: [XCUIAccessibilityAuditType] = [
			.contrast, .elementDetection, .hitRegion, .sufficientElementDescription, .dynamicType, .textClipped, .trait,
		]
		for check in checks {
			try app.performAccessibilityAudit(for: check, isLetOff)
		}
	}

	/// The WCAG contrast ratio of an element's text against its background,
	/// from its rendered pixels: the background is the median pixel and the
	/// text the darkest (or, for light text, the lightest) 1%, the cores of
	/// the glyphs, which cover only a small part of a label's frame.
	private static func renderedContrast(of image: UIImage) -> Double {
		guard let cgImage = image.cgImage, let sRGB = CGColorSpace(name: CGColorSpace.sRGB) else { return 0 }
		let width = cgImage.width
		let height = cgImage.height
		var pixels = [UInt8](repeating: 0, count: width * height * 4)
		let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
			guard let context = CGContext(
				data: buffer.baseAddress,
				width: width,
				height: height,
				bitsPerComponent: 8,
				bytesPerRow: width * 4,
				space: sRGB,
				bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
			) else { return false }
			context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
			return true
		}
		guard drawn, !pixels.isEmpty else { return 0 }

		func linear(_ channel: UInt8) -> Double {
			let value = Double(channel) / 255
			return value <= 0.03928 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
		}
		let luminances = stride(from: 0, to: pixels.count, by: 4).map { index in
			0.2126 * linear(pixels[index]) + 0.7152 * linear(pixels[index + 1]) + 0.0722 * linear(pixels[index + 2])
		}.sorted()
		let share = max(1, luminances.count / 100)
		let background = luminances[luminances.count / 2]
		let darkText = luminances.prefix(share).reduce(0, +) / Double(share)
		let lightText = luminances.suffix(share).reduce(0, +) / Double(share)
		return max((background + 0.05) / (darkText + 0.05), (lightText + 0.05) / (background + 0.05))
	}
}
