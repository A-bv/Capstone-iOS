import SwiftUI

extension DynamicTypeSize {
	/// From the second accessibility text size, a bar floating at the bottom
	/// would cover the page or keep its text small: it goes in the page.
	var putsBarsInPage: Bool { self >= .accessibility2 }
}

extension View {
	/// A screen's main action, floating at its bottom. At the largest text
	/// sizes it's at the end of the page instead, where it can grow: end the
	/// page with `endingWithBar` and the same bar.
	func bottomBar(ground: Color = .groundBottom, spacing: CGFloat? = nil, @ViewBuilder _ bar: () -> some View) -> some View {
		modifier(FloatingBottomBar(ground: ground, spacing: spacing, bar: bar()))
	}

	/// Ends a page with its bar at the text sizes where the bar doesn't float.
	func endingWithBar(@ViewBuilder _ bar: () -> some View) -> some View {
		modifier(BarInPage(bar: bar()))
	}
}

private struct FloatingBottomBar<Bar: View>: ViewModifier {
	let ground: Color
	let spacing: CGFloat?
	let bar: Bar

	@Environment(\.dynamicTypeSize) private var dynamicTypeSize

	func body(content: Content) -> some View {
		content.safeAreaInset(edge: .bottom, spacing: spacing) {
			if !dynamicTypeSize.putsBarsInPage {
				bar.bottomBarBackdrop(ground)
			}
		}
	}
}

private struct BarInPage<Bar: View>: ViewModifier {
	let bar: Bar

	@Environment(\.dynamicTypeSize) private var dynamicTypeSize

	func body(content: Content) -> some View {
		VStack(spacing: 0) {
			content
			if dynamicTypeSize.putsBarsInPage { bar.padding(.bottom, Spacing.large) }
		}
	}
}

/// A screen's one or two main buttons, for its `bottomBar`: one above the
/// other, or side by side on an iPhone on its side, where height is short.
struct BottomButtons<Content: View>: View {
	@ViewBuilder let content: Content

	@Environment(\.verticalSizeClass) private var verticalSizeClass
	@Environment(\.dynamicTypeSize) private var dynamicTypeSize

	var body: some View {
		let layout = verticalSizeClass == .compact && !dynamicTypeSize.putsBarsInPage
			? AnyLayout(HStackLayout(spacing: Spacing.small))
			: AnyLayout(VStackLayout(spacing: Spacing.small))
		layout { content }
			.padding(.horizontal, Spacing.large)
			.padding(.bottom, Spacing.small)
	}
}

extension View {
	/// Marks a part of a bottom bar, so UI tests can tell text hidden under it
	/// from text on screen. Its controls stay separate VoiceOver elements.
	func floatingBar() -> some View {
		voiceOverSection()
			.accessibilityIdentifier("floatingBar")
	}

	/// The page's ground behind a bottom bar: opaque behind the bar itself,
	/// however tall, and fading out just above it, so content scrolling
	/// under the bar fades away instead of showing between its buttons.
	func bottomBarBackdrop(_ ground: Color = .groundBottom) -> some View {
		let fade: CGFloat = 32
		return background(alignment: .bottom) {
			VStack(spacing: 0) {
				LinearGradient(colors: [ground.opacity(0), ground], startPoint: .top, endPoint: .bottom)
					.frame(height: fade)
				ground
			}
			.padding(.top, -fade)
			.ignoresSafeArea(edges: [.bottom, .horizontal])
			.allowsHitTesting(false)
			.accessibilityHidden(true)
		}
	}

	/// For a scrolling tab root: what scrolls behind the tab bar fades into
	/// the page, so no half-hidden title or button shows around it.
	func tabBarFade() -> some View {
		overlay(alignment: .bottom) {
			Color.clear
				.frame(maxWidth: .infinity)
				.frame(height: 0)
				.bottomBarBackdrop()
		}
	}
}
