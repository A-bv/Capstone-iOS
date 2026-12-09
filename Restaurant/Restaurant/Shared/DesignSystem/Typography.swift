import SwiftUI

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
	static let body17 = Font.custom("Karla-Regular", size: 17, relativeTo: .body)
	/// Row titles and secondary buttons, 17 pt.
	static let body17Semibold = Font.custom("Karla-SemiBold", size: 17, relativeTo: .body)
	/// Prices and primary buttons, 17 pt.
	static let body17Bold = Font.custom("Karla-Bold", size: 17, relativeTo: .body)
	/// Secondary lines and helper text, 14 pt.
	static let secondary = Font.custom("Karla-Regular", size: 14, relativeTo: .subheadline)
	/// Chips and segmented controls, 14 pt.
	static let secondaryBold = Font.custom("Karla-Bold", size: 14, relativeTo: .subheadline)
	/// Capitalized labels above groups, 12 pt.
	static let eyebrow = Font.custom("Karla-Bold", size: 12, relativeTo: .caption)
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
