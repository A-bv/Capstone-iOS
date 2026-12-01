import SwiftUI

/// The wordmark on an opaque cream capsule, for the top of photo headers.
/// Opaque because glass darkens over a photo and the wordmark is dark green.
/// An explicit width: without one, iOS 26 fits a toolbar image into a
/// square and the wordmark shrinks to a dot.
struct LogoBadge: View {
	var body: some View {
		Image("littleLemonBanner")
			.resizable()
			.scaledToFit()
			.frame(width: 112, height: 24)
			.padding(.horizontal, Spacing.medium)
			.padding(.vertical, Spacing.small + 2)
			.background(Color(light: 0xFFFDF8, dark: 0xFFFDF8).opacity(0.94), in: Capsule())
			.overlay(Capsule().strokeBorder(Color.white.opacity(0.6), lineWidth: 1))
			.shadow(color: .black.opacity(0.18), radius: 10, y: 4)
			.accessibilityLabel(Text(verbatim: "Little Lemon"))
	}
}
