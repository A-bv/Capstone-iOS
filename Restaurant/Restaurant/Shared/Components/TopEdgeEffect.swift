import SwiftUI

/// iOS 26 fades content under the bar into the background, which washes out
/// a photo's top. Screens with a photo under the bar hide it while the photo
/// is there; it comes back once content scrolls under the bar.
struct TopEdgeEffect: ViewModifier {
	let isHidden: Bool

	func body(content: Content) -> some View {
		if #available(iOS 26.0, *) {
			content.scrollEdgeEffectHidden(isHidden, for: .top)
		} else {
			content
		}
	}
}
