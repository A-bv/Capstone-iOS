import SwiftUI

/// A small uppercase caption above a group, like "YOUR ITEMS".
struct SectionCaption: View {
	let text: LocalizedStringKey

	init(_ text: LocalizedStringKey) {
		self.text = text
	}

	var body: some View {
		Text(text)
			.eyebrowStyle()
			.fixedSize(horizontal: false, vertical: true)
			.padding(.horizontal, Spacing.xSmall)
			.spokenAsWritten(text)
			.accessibilityAddTraits(.isHeader)
	}
}
