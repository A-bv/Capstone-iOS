import SwiftUI

/// The caption of a part of the dish's page, on the page's left edge like the
/// course above the name.
struct DishCaption: View {
	let text: LocalizedStringKey

	init(_ text: LocalizedStringKey) {
		self.text = text
	}

	var body: some View {
		Text(text)
			.eyebrowStyle()
			.fixedSize(horizontal: false, vertical: true)
			.spokenAsWritten(text)
			.accessibilityAddTraits(.isHeader)
	}
}
