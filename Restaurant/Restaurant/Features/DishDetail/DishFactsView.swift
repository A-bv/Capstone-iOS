import SwiftUI

/// What is in the dish: calories and diet, allergens, then ingredients.
struct DishFactsView: View {
	let facts: DishFacts

	var body: some View {
		VStack(alignment: .leading, spacing: Spacing.small) {
			chipRow
			if !facts.allergens.isEmpty {
				allergens
			}
			ingredients
		}
	}

	/// Calories and diet, as small chips on one line under the name. Where
	/// they don't fit, they drop their icons, then wrap at large text sizes.
	private var chipRow: some View {
		ViewThatFits(in: .horizontal) {
			chips(icons: true, in: HStackLayout(spacing: 6))
			chips(icons: false, in: HStackLayout(spacing: 6))
			chips(icons: true, in: FlowLayout(spacing: 6))
		}
	}

	private func chips(icons: Bool, in layout: some Layout) -> some View {
		AnyLayout(layout) {
			FactChip(systemImage: icons ? "flame" : nil, text: Text("\(facts.calories) kcal"))
			ForEach(facts.tags) { tag in
				FactChip(systemImage: icons ? tag.systemImage : nil, text: Text(verbatim: tag.title))
			}
		}
	}

	/// "Contains gluten and milk.": a line of text under the chips, found
	/// without taking over the page.
	private var allergens: some View {
		Label {
			Text("Contains \(facts.allergens.map(\.title).formatted(.list(type: .and))).")
		} icon: {
			Image(systemName: "exclamationmark.triangle")
				.foregroundStyle(Color.terracotta)
		}
		.font(.secondary)
		.foregroundStyle(Color.inkSecondary)
		.fixedSize(horizontal: false, vertical: true)
	}

	private var ingredients: some View {
		let list = facts.ingredients.formatted(.list(type: .and))
		return Text("\(Text("Ingredients:").font(.secondaryBold).foregroundStyle(Color.ink)) \(list)")
			.font(.secondary)
			.foregroundStyle(Color.inkSecondary)
			.fixedSize(horizontal: false, vertical: true)
	}
}

/// "320 kcal", "Vegetarian": a fact about the dish in a small capsule.
private struct FactChip: View {
	let systemImage: String?
	let text: Text

	var body: some View {
		HStack(spacing: 6) {
			if let systemImage {
				Image(systemName: systemImage)
			}
			text
		}
		.foregroundStyle(Color.brandText)
		.font(.secondaryBold)
		.lineLimit(1)
		.minimumScaleFactor(0.7)
		.padding(.horizontal, 10)
		.padding(.vertical, 6)
		.background(Color.brand.opacity(0.1), in: Capsule())
		.accessibilityElement(children: .combine)
	}
}
