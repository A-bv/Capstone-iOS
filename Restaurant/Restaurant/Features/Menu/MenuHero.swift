import SwiftUI

/// The top of the menu: the restaurant's own photo running under the status
/// bar, with the screen's title. The photo moves at under half the scroll speed, so
/// the page feels layered, and stretches when the menu is pulled down.
struct MenuHero: View {
	/// The height of the status and navigation bars, which the photo runs under.
	let topInset: CGFloat
	/// The photo's height under the bars. The menu sizes it to the screen,
	/// so the first row of dishes ends just above the tab bar.
	let height: CGFloat
	/// Set while the photo is still under the bar, so the menu keeps a
	/// light status bar over it.
	@Binding var isUnderBar: Bool

	@State private var minY: CGFloat = 0
	@State private var textHeight: CGFloat = 0
	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	@Environment(\.verticalSizeClass) private var verticalSizeClass

	private var isOnItsSide: Bool { verticalSizeClass == .compact }

	var body: some View {
		VStack(alignment: .leading, spacing: Spacing.small) {
			// On an iPhone on its side the photo is a strip: the title comes
			// right under the bar, without the line above it.
			Spacer(minLength: topInset + (isOnItsSide ? 0 : 40))
			VStack(alignment: .leading, spacing: Spacing.small) {
				if !isOnItsSide {
					Text("Mediterranean · Chicago")
						.eyebrowStyle(.white.opacity(0.85))
						// Decoration: VoiceOver's top section is the title and its line.
						.accessibilityHidden(true)
				}
				// A plain title: the menu is the same for everyone, so it doesn't
				// greet by name or by the time of day.
				Text("Our menu")
					.font(.display)
					.limitedToWholeWords()
					.foregroundStyle(.white)
					.shadow(color: .black.opacity(0.45), radius: 10)
					.fixedSize(horizontal: false, vertical: true)
					.accessibilityAddTraits(.isHeader)
					.screenTitle(isPushed: false)
				Text("Family recipes, served with a modern twist.")
					.font(.secondary)
					.foregroundStyle(.white.opacity(0.92))
					.fixedSize(horizontal: false, vertical: true)
			}
			.padding(.bottom, Spacing.xxLarge + Spacing.small)
			.onGeometryChange(for: CGFloat.self, of: \.size.height) { textHeight = $0 }
		}
		.padding(.horizontal, Spacing.xLarge)
		.frame(maxWidth: .infinity, minHeight: height + topInset, alignment: .bottomLeading)
		.background {
			photo
				// The clip grows upward with the pull, so the stretched
				// photo fills the gap above the header and the page's
				// ground never shows there.
				.clipShape(HeroClip(extraTop: stretch))
				// To the screen's sides, past the island when it's on its side.
				.ignoresSafeArea(edges: .horizontal)
		}
		.padding(.top, -topInset)
		.onGeometryChange(for: CGFloat.self) { proxy in
			proxy.frame(in: .scrollView).minY
		} action: { newValue in
			minY = newValue
			let underBar = newValue > -(height - 40)
			if underBar != isUnderBar { isUnderBar = underBar }
		}
	}

	private var photo: some View {
		GeometryReader { proxy in
			HeroPhoto()
				.frame(width: proxy.size.width, height: proxy.size.height + stretch)
				.offset(y: parallaxOffset - stretch)
				.overlay { HeroScrim(textHeight: textHeight, lowestStart: 0.58).offset(y: -stretch) }
		}
		.accessibilityHidden(true)
	}

	// In the scroll view's coordinates the hero's top sits at 0 at rest,
	// above 0 once scrolled, and below 0 when the menu is pulled down.

	/// How far the menu is pulled down past its top.
	private var stretch: CGFloat {
		max(0, minY)
	}

	/// Scrolling up moves the photo down at 45% of the scroll speed.
	private var parallaxOffset: CGFloat {
		guard !reduceMotion else { return 0 }
		return max(0, -minY) * 0.45
	}
}

/// The header's shape: square at the top, rounded at the bottom, and taller
/// by `extraTop` above its own bounds.
private struct HeroClip: Shape {
	var extraTop: CGFloat

	func path(in rect: CGRect) -> Path {
		var grown = rect
		grown.origin.y -= extraTop
		grown.size.height += extraTop
		return UnevenRoundedRectangle(bottomLeadingRadius: CornerRadius.sheet, bottomTrailingRadius: CornerRadius.sheet, style: .continuous).path(in: grown)
	}
}
