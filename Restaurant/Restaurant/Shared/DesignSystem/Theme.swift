import SwiftUI

/// The spacing scale, on a 4-point grid, so components pull from one set of
/// values instead of scattering magic numbers.
enum Spacing {
	/// Icon to label.
	static let xSmall: CGFloat = 4
	/// Inside a group.
	static let small: CGFloat = 8
	/// Between cards.
	static let medium: CGFloat = 12
	/// Screen side margin.
	static let large: CGFloat = 16
	/// Between blocks.
	static let xLarge: CGFloat = 24
	/// Under a section title.
	static let xxLarge: CGFloat = 32
	/// Between courses.
	static let xxxLarge: CGFloat = 40
}

/// Corner radii. Shapes are continuous (iOS-style), and a shape inside
/// another uses the outer radius minus the inset, so the corners stay parallel.
enum CornerRadius {
	static let small: CGFloat = 8
	static let medium: CGFloat = 12
	/// Thumbnails.
	static let thumbnail: CGFloat = 18
	/// Tiles and chips.
	static let tile: CGFloat = 20
	/// Panels inside cards (card minus an 8-point inset).
	static let panel: CGFloat = 26
	/// Cards and groups.
	static let card: CGFloat = 34
	/// Sheets.
	static let sheet: CGFloat = 40
}

/// Sizes that come from the platform rather than the visual design.
enum Metrics {
	/// The smallest tap target, per Apple's guidelines.
	static let minimumTapTarget: CGFloat = 44
	/// Round icon buttons and the avatar.
	static let controlSize: CGFloat = 48
	/// The tinted tile behind a row's icon.
	static let iconTile: CGFloat = 40
	/// How far a tab's first screen lifts its title into the place of its
	/// empty navigation bar, which is 44 points high.
	static let emptyBarLift: CGFloat = 36
	/// The Cancel bar at the top of a form sheet, with the sheet's top margin.
	static let sheetBarHeight: CGFloat = 64
}

extension ShapeStyle where Self == Color {
	/// A muted secondary text color that, unlike the system `.secondary`,
	/// clears the 4.5:1 WCAG contrast bar for small text in light and dark.
	static var readableSecondary: Color { .primary.opacity(0.6) }
}
