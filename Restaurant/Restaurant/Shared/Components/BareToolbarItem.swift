import SwiftUI

/// A toolbar item that draws its own background. On iOS 26 the bar wraps
/// items in a glass capsule; the logo, the basket and the avatar already
/// have their own shape, so the capsule would only frame them twice and
/// clip the basket's badge.
struct BareToolbarItem<Content: View>: ToolbarContent {
	let placement: ToolbarItemPlacement
	@ViewBuilder let content: () -> Content

	var body: some ToolbarContent {
		if #available(iOS 26.0, *) {
			ToolbarItem(placement: placement, content: content)
				.sharedBackgroundVisibility(.hidden)
		} else {
			ToolbarItem(placement: placement, content: content)
		}
	}
}
