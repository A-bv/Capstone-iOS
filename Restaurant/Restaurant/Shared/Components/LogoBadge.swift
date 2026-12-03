import SwiftUI

/// The wordmark in cream, for the top of photo headers. It sits straight on
/// the photo with a soft shadow and no capsule: a capsule made it look like
/// a button, and it isn't one.
struct LogoBadge: View {
	var body: some View {
		Image("LogoOnPhoto")
			.resizable()
			.scaledToFit()
			.frame(width: 124, height: 34)
			.shadow(color: .black.opacity(0.45), radius: 8, y: 2)
			.accessibilityLabel(Text(verbatim: "Little Lemon"))
			.accessibilityAddTraits(.isImage)
	}
}
