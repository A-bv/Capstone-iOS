import SwiftUI

/// A screen's title in the menu serif, at the top of its content. Once it has
/// scrolled under the navigation bar, the bar shows it instead (see
/// `barTitle(_:isShown:)`), so the screen always says where the person is.
struct ScreenHeader: View {
	let title: LocalizedStringResource
	var subtitle: LocalizedStringKey?
	/// Set on a tab's first screen. Its bar has no back button, so the title
	/// moves up into the bar's place instead of leaving an empty band above it.
	var isTabRoot = false
	/// Off when the title and the content it names form one section together.
	var isSection = true
	@Binding var isScrolledAway: Bool

	var body: some View {
		VStack(alignment: .leading, spacing: Spacing.xSmall) {
			// A tab's own title is large; a pushed screen's is smaller, so a
			// long French title doesn't fill the top of a small iPhone.
			Text(title)
				.font(isTabRoot ? .display : .sectionTitle)
				// Only the 52 pt tab title would break its words; a pushed
				// screen's title keeps growing with the text under it.
				.dynamicTypeSize(...(isTabRoot ? DynamicTypeSize.accessibility1 : .accessibility5))
				.foregroundStyle(Color.ink)
				.fixedSize(horizontal: false, vertical: true)
				.accessibilityAddTraits(.isHeader)
				.screenTitle(isPushed: !isTabRoot)
			if let subtitle {
				Text(subtitle)
					.font(.body17)
					.foregroundStyle(Color.inkSecondary)
					.fixedSize(horizontal: false, vertical: true)
			}
		}
		.frame(maxWidth: .infinity, alignment: .leading)
		// A section, so VoiceOver's Containers rotor can go back up to it.
		.modifier(SectionIfNeeded(isSection: isSection))
		.padding(.horizontal, Spacing.xSmall)
		// In the scroll view's coordinates the content's top is 0 at rest, so
		// the title has gone under the bar once its bottom is above 0, or
		// above the bar's place when it started there.
		.onGeometryChange(for: Bool.self) { [lift] proxy in
			proxy.frame(in: .scrollView).maxY < -lift
		} action: { newValue in
			isScrolledAway = newValue
		}
		.padding(.top, -lift)
	}

	/// How far the title moves up into the bar's place.
	private var lift: CGFloat {
		isTabRoot ? Metrics.emptyBarLift : 0
	}
}

private struct SectionIfNeeded: ViewModifier {
	let isSection: Bool

	func body(content: Content) -> some View {
		if isSection {
			content.voiceOverSection()
		} else {
			content
		}
	}
}

extension View {
	/// The screen's title in the navigation bar, shown only once the serif
	/// title at the top of the content has scrolled away.
	func barTitle(_ title: LocalizedStringResource, isShown: Bool) -> some View {
		navigationTitle(Text(title))
			.navigationBarTitleDisplayMode(.inline)
			.toolbar {
				// Always in the bar, so a tab's first screen, which has no
				// back button, still gets a bar; an empty bar isn't drawn,
				// and content then scrolls up under the clock. While the
				// serif title is on screen it is invisible and hidden from
				// accessibility, so it doesn't count as unreadable text.
				ToolbarItem(placement: .principal) {
					Text(title)
						.font(.body17Bold)
						.foregroundStyle(Color.ink)
						.opacity(isShown ? 1 : 0)
						.accessibilityHidden(!isShown)
						.animation(.easeOut(duration: 0.15), value: isShown)
				}
			}
	}
}
