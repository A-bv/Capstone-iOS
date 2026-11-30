import XCTest

@MainActor
final class RestaurantUITests: XCTestCase {

	override func setUp() {
		continueAfterFailure = false
	}

	/// Registers a new account, then walks onboarding → menu → profile,
	/// running an accessibility audit on the screens that don't depend on the
	/// network, so the check stays deterministic on CI.
	func testOnboardingToMenuAndProfile() throws {
		let app = XCUIApplication()
		// Start logged out, and pin the language so the assertions below are
		// stable regardless of the device's locale.
		app.launchArguments = ["--uitesting-reset", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
		app.launch()

		// Onboarding is shown first and asks only for an email and a phone.
		XCTAssertTrue(app.staticTexts["Get started"].waitForExistence(timeout: 10))
		try auditAccessibility(app)

		let signUp = app.buttons["Continue"]
		XCTAssertFalse(signUp.isEnabled, "Continue waits for a valid email and phone")

		app.textFields["Email"].tap()
		app.textFields["Email"].typeText("jane@example.com")
		app.textFields["Phone"].tap()
		app.textFields["Phone"].typeText("3125550142")

		XCTAssertTrue(signUp.isEnabled, "Continue should enable once the form is valid")
		signUp.tap()

		// Signing up opens the menu, which reaches the profile from the avatar
		// in the navigation bar instead of a tab bar.
		let profile = app.navigationBars.buttons["Profile"]
		XCTAssertTrue(profile.waitForExistence(timeout: 10))
		XCTAssertFalse(app.tabBars.firstMatch.exists, "The menu has no tab bar")

		// The profile shows the account we just created.
		profile.tap()
		XCTAssertTrue(app.staticTexts["jane@example.com"].waitForExistence(timeout: 5))
		try auditAccessibility(app)
	}

	/// Runs a full accessibility audit, ignoring two known false positives.
	/// Every other finding, on every element, still fails the test.
	/// - The human-readable heuristic (`sufficientElementDescription`) flags an
	///   email address because it has no spaces and an "@", yet the email is
	///   legitimate, correctly labelled content.
	/// - On text fields, the Dynamic Type and clipped-text checks read UIKit's
	///   `adjustsFontForContentSizeCategory`, which SwiftUI leaves off for a
	///   custom font even when it's tied to a text style. The fields do grow
	///   (checked by hand at the accessibility sizes), and a one-line field
	///   scrolls its text sideways rather than clipping it.
	private func auditAccessibility(_ app: XCUIApplication) throws {
		try app.performAccessibilityAudit { issue in
			let isEmailLabel = issue.auditType == .sufficientElementDescription
				&& (issue.element?.label.contains("@") ?? false)
			let isScalingTextField = [.dynamicType, .textClipped].contains(issue.auditType)
				&& issue.element?.elementType == .textField
			return isEmailLabel || isScalingTextField
		}
	}
}
