import SwiftUI

/// The shade over a hero photo: dark at the top for the status bar and the
/// controls, clear in the middle, then dark enough at the bottom that white
/// text clears 4.5:1 even over the brightest food.
struct HeroScrim: View {
	var body: some View {
		LinearGradient(
			stops: [
				.init(color: .black.opacity(0.45), location: 0),
				.init(color: .black.opacity(0.05), location: 0.2),
				.init(color: .black.opacity(0.6), location: 0.4),
				.init(color: .black.opacity(0.9), location: 0.68),
			],
			startPoint: .top,
			endPoint: .bottom
		)
		.accessibilityHidden(true)
	}
}
