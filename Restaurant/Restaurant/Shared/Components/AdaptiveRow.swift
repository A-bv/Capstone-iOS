import SwiftUI

/// A row that becomes a column at large text sizes, where the texts side by
/// side would break in the middle of a word. The content is told which one it
/// is in, to leave out a spacer or a dotted line in the column.
struct AdaptiveRow<Content: View>: View {
	/// The text size from which the row is a column.
	var stacksFrom: DynamicTypeSize = .accessibility1
	var alignment: VerticalAlignment = .center
	var spacing: CGFloat?
	var stackedSpacing: CGFloat = 2
	@ViewBuilder let content: (_ isStacked: Bool) -> Content

	@Environment(\.dynamicTypeSize) private var dynamicTypeSize

	var body: some View {
		let isStacked = dynamicTypeSize >= stacksFrom
		let layout = isStacked
			? AnyLayout(VStackLayout(alignment: .leading, spacing: stackedSpacing))
			: AnyLayout(HStackLayout(alignment: alignment, spacing: spacing))
		layout { content(isStacked) }
	}
}
