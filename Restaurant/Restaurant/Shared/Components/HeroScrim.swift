import SwiftUI

/// The shade over a hero photo: dark at the top for the status bar and the
/// controls, clear in the middle so the food shows, then dark enough under
/// the text that white text clears 4.5:1 even over the brightest food.
struct HeroScrim: View {
	/// Where the text starts, as a share of the photo's height. The shade
	/// darkens from there down.
	var textStart: CGFloat = 0.4

	var body: some View {
		LinearGradient(
			stops: [
				.init(color: .black.opacity(0.45), location: 0),
				.init(color: .black.opacity(0.05), location: 0.2),
				.init(color: .black.opacity(0.6), location: textStart),
				.init(color: .black.opacity(0.9), location: min(1, textStart + 0.28)),
			],
			startPoint: .top,
			endPoint: .bottom
		)
		.accessibilityHidden(true)
	}
}
