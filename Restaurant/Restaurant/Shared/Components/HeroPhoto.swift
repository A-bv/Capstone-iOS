import SwiftUI

/// The photo at the top of the menu and of the sign-in screen, filling its
/// frame. Drawn rather than an `Image` scaled to fill: that one runs past its
/// frame, clipped or not, and on an iPhone on its side its section covered the
/// whole form for VoiceOver.
struct HeroPhoto: View {
	var body: some View {
		Canvas { context, size in
			let photo = context.resolve(Image("MenuHeaderImage"))
			let scale = max(size.width / photo.size.width, size.height / photo.size.height)
			let filled = CGSize(width: photo.size.width * scale, height: photo.size.height * scale)
			context.draw(photo, in: CGRect(
				origin: CGPoint(x: (size.width - filled.width) / 2, y: (size.height - filled.height) / 2),
				size: filled
			))
		}
		.accessibilityIgnoresInvertColors()
		.accessibilityHidden(true)
	}
}
