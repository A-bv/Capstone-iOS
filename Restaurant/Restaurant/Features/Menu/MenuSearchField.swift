import SwiftUI

/// The search field that sits across the bottom edge of the hero photo.
struct MenuSearchField: View {
	@Binding var text: String
	var isFocused: FocusState<Bool>.Binding

	var body: some View {
		HStack(spacing: Spacing.medium) {
			Image(systemName: "magnifyingglass")
				.font(.body17Semibold)
				.foregroundStyle(Color.inkSecondary)
				.accessibilityHidden(true)

			TextField("Search the menu", text: $text)
				.font(.body17)
				.foregroundStyle(Color.ink)
				.submitLabel(.search)
				.autocorrectionDisabled()
				.focused(isFocused)
				// The title only shows as the placeholder, which VoiceOver
				// stops reading once something is typed.
				.accessibilityLabel(Text("Search the menu"))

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
		.background(Color.surface, in: Capsule())
		.overlay(Capsule().strokeBorder(Color.hairline, lineWidth: 1))
		.cardShadow()
	}
}
