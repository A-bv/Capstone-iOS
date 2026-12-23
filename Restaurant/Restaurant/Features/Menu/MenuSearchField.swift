import SwiftUI

/// The search field that sits across the bottom edge of the hero photo.
struct MenuSearchField: View {
	@Binding var text: String
	var isFocused: FocusState<Bool>.Binding

	@Environment(\.dynamicTypeSize) private var dynamicTypeSize

	var body: some View {
		HStack(spacing: Spacing.medium) {
			Image(systemName: "magnifyingglass")
				.font(.body17Semibold)
				.foregroundStyle(Color.inkSecondary)
				.allowsHitTesting(false)
				.accessibilityHidden(true)

			// The placeholder is drawn apart and hidden from VoiceOver, which
			// otherwise reads it after the label: the same words twice.
			TextField("Search the menu", text: $text, prompt: Text(verbatim: ""))
				.font(.body17)
				.foregroundStyle(Color.ink)
				.submitLabel(.search)
				.autocorrectionDisabled()
				.focused(isFocused)
				.frame(minHeight: Metrics.minimumTapTarget)
				// The title only shows as the placeholder, which VoiceOver
				// stops reading once something is typed.
				.accessibilityLabel(Text("Search the menu"))
				.background(alignment: .leading) {
					if text.isEmpty {
						// Shorter at accessibility text sizes, where the whole
						// line is cut off.
						Text(dynamicTypeSize.isAccessibilitySize ? "Search" : "Search the menu")
							.font(.body17)
							.foregroundStyle(Color.inkSecondary)
							.lineLimit(1)
							.minimumScaleFactor(0.75)
							.allowsHitTesting(false)
							.accessibilityHidden(true)
					}
				}

			if !text.isEmpty {
				Button {
					text = ""
				} label: {
					Image(systemName: "xmark.circle.fill")
						.foregroundStyle(Color.inkSecondary)
						.frame(minWidth: Metrics.minimumTapTarget, minHeight: Metrics.minimumTapTarget)
				}
				.buttonStyle(.plain)
				.accessibilityLabel(Text("Clear search"))
			}
		}
		.padding(.leading, Spacing.large + Spacing.xSmall)
		.padding(.trailing, text.isEmpty ? Spacing.large + Spacing.xSmall : Spacing.xSmall)
		.frame(minHeight: 56)
		.fieldSurface(Capsule()) { isFocused.wrappedValue = true }
		.cardShadow()
	}
}
