import SwiftUI

/// The end of the menu: the lemon from the logo and the restaurant's name,
/// faint, like the last line of a printed menu.
struct MenuFooter: View {
	var body: some View {
		VStack(spacing: Spacing.medium) {
			Image("LemonMark")
				.resizable()
				.scaledToFit()
				.frame(width: 64)
				.opacity(0.55)
			Text(verbatim: "Little Lemon")
				.font(.sectionTitle)
				.foregroundStyle(Color.inkSecondary)
			Text("Mediterranean · Chicago")
				.eyebrowStyle()
				.accessibilityHidden(true)
		}
		.padding(.top, Spacing.xxxLarge)
		.padding(.bottom, Spacing.xxLarge)
		.accessibilityHidden(true)
	}
}
