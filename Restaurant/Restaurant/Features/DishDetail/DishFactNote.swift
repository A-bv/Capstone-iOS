import SwiftUI

/// "Did you know?": something to tell about the dish.
struct DishFactNote: View {
	let facts: DishFacts

	var body: some View {
		VStack(alignment: .leading, spacing: Spacing.small) {
			DishCaption("Did you know?")
			Text(verbatim: facts.fact)
				.font(.secondary)
				.foregroundStyle(Color.inkSecondary)
				.fixedSize(horizontal: false, vertical: true)
		}
	}
}
