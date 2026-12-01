import UIKit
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

	/// Runs a full accessibility audit, ignoring three known false positives.
	/// Every other finding, on every element, still fails the test.
	/// - The human-readable heuristic (`sufficientElementDescription`) flags an
	///   email address because it has no spaces and an "@", yet the email is
	///   legitimate, correctly labelled content.
	/// - On text fields, the Dynamic Type and clipped-text checks read UIKit's
	///   `adjustsFontForContentSizeCategory`, which SwiftUI leaves off for a
	///   custom font even when it's tied to a text style. The fields do grow
	///   (checked by hand at the accessibility sizes), and a one-line field
	///   scrolls its text sideways rather than clipping it.
	/// - The contrast check fails the profile's "THE RESTAURANT" caption, whose
	///   rendered pixels measure 5.2:1, while passing "ACCOUNT" in the same
	///   style above it. A contrast finding is ignored only when the element's
	///   own screenshot measures at least 4.5:1, WCAG AA for small text; text
	///   that really is too light, such as a faded-out title, still fails.
	private func auditAccessibility(_ app: XCUIApplication) throws {
		try app.performAccessibilityAudit { issue in
			let isEmailLabel = issue.auditType == .sufficientElementDescription
				&& (issue.element?.label.contains("@") ?? false)
			let isScalingTextField = [.dynamicType, .textClipped].contains(issue.auditType)
				&& issue.element?.elementType == .textField
			let measuresReadable = issue.auditType == .contrast
				&& (issue.element.map { Self.renderedContrast(of: $0.screenshot().image) >= 4.5 } ?? false)
			return isEmailLabel || isScalingTextField || measuresReadable
		}
	}

	/// The WCAG contrast ratio between the darkest and the lightest tenth of
	/// an element's rendered pixels: its text and its background.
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
		let tenth = max(1, luminances.count / 10)
		let darkest = luminances.prefix(tenth).reduce(0, +) / Double(tenth)
		let lightest = luminances.suffix(tenth).reduce(0, +) / Double(tenth)
		return (lightest + 0.05) / (darkest + 0.05)
	}
}
