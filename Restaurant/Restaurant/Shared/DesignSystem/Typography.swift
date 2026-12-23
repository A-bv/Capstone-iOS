import Observation
import SwiftUI
import UIKit

/// The type scale: a menu serif (Markazi Text) for names and titles, and Karla
/// for the interface. Each style is tied to a system text style, so it grows
/// and shrinks with Dynamic Type. Markazi is only used at 24 pt and above,
/// where its small details stay readable.
extension Font {
	/// Screen titles, 52 pt.
	static let display = Font.custom("MarkaziText-SemiBold", size: 52, relativeTo: .largeTitle)
	/// Section titles and the profile name, 32 pt.
	static let sectionTitle = Font.custom("MarkaziText-SemiBold", size: 32, relativeTo: .title)
	/// Dish names and amounts, 24 pt.
	static let dishName = Font.custom("MarkaziText-SemiBold", size: 24, relativeTo: .title3)

	/// Body text, 17 pt.
	@MainActor static var body17: Font { karla("Karla-Regular", 17, .body) }
	/// Row titles and secondary buttons, 17 pt.
	@MainActor static var body17Semibold: Font { karla("Karla-SemiBold", 17, .body) }
	/// Prices and primary buttons, 17 pt.
	static let body17Bold = Font.custom("Karla-Bold", size: 17, relativeTo: .body)
	/// Secondary lines and helper text, 14 pt.
	@MainActor static var secondary: Font { karla("Karla-Regular", 14, .subheadline) }
	/// Chips and segmented controls, 14 pt.
	static let secondaryBold = Font.custom("Karla-Bold", size: 14, relativeTo: .subheadline)
	/// Capitalized labels above groups, 12 pt.
	static let eyebrow = Font.custom("Karla-Bold", size: 12, relativeTo: .caption)

	/// The system's Bold Text setting doesn't reach a custom font, so the
	/// bold face is picked here.
	@MainActor private static func karla(_ face: String, _ size: CGFloat, _ style: Font.TextStyle) -> Font {
		.custom(BoldText.shared.isOn ? "Karla-Bold" : face, size: size, relativeTo: style)
	}
}

/// Follows the system's Bold Text setting, so text on screen changes with it.
@MainActor
@Observable
private final class BoldText {
	static let shared = BoldText()
	private(set) var isOn = UIAccessibility.isBoldTextEnabled

	private init() {
		NotificationCenter.default.addObserver(forName: UIAccessibility.boldTextStatusDidChangeNotification, object: nil, queue: .main) { _ in
			MainActor.assumeIsolated { BoldText.shared.isOn = UIAccessibility.isBoldTextEnabled }
		}
	}
}

extension View {
	/// Stops a large title or a bottom bar from growing past the first
	/// accessibility text size: beyond it, a 52 pt title breaks its words and a
	/// bar covers the screen of a small iPhone. Running text still grows to the
	/// largest size.
	func limitedToFirstAccessibilitySize() -> some View {
		dynamicTypeSize(...DynamicTypeSize.accessibility1)
	}

	/// A capitalized label above a group, such as "YOUR ITEMS".
	func eyebrowStyle(_ color: Color = .inkCaption) -> some View {
		font(.eyebrow)
			.tracking(1.2)
			.textCase(.uppercase)
			.foregroundStyle(color)
	}
}
