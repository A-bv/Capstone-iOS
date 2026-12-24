import SwiftUI

/// The shade over a hero photo: dark at the top for the status bar and the
/// controls, clear in the middle so the food shows, then dark enough under
/// the text that white text clears 4.5:1 even over the brightest food.
struct HeroScrim: View {
	/// The height of the text at the photo's foot. The shade darkens from just
	/// above it down, so the first line stays readable on a short photo.
	var textHeight: CGFloat = 0
	/// Where the shade starts at the lowest, as a share of the photo's height:
	/// a tall photo is dark well above its text.
	var lowestStart: CGFloat = 0.4

	var body: some View {
		GeometryReader { proxy in
			let textTop = proxy.size.height > 0 ? 1 - textHeight / proxy.size.height : 1
			let start = min(lowestStart, max(0.21, textTop * 0.9))
			LinearGradient(
				stops: [
					.init(color: .black.opacity(0.45), location: 0),
					.init(color: .black.opacity(0.05), location: 0.2),
					.init(color: .black.opacity(0.6), location: start),
					.init(color: .black.opacity(0.9), location: min(1, start + 0.28)),
				],
				startPoint: .top,
				endPoint: .bottom
			)
		}
		.accessibilityHidden(true)
	}
}
