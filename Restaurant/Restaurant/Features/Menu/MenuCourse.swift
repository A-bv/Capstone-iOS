import SwiftUI

/// A course of the menu: its name, how many dishes it has, then the dishes.
struct MenuCourse: View {
	let section: MenuSection

	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	@Environment(\.dynamicTypeSize) private var dynamicTypeSize

	var body: some View {
		VStack(alignment: .leading, spacing: Spacing.large) {
			HStack(alignment: .firstTextBaseline) {
				Text(verbatim: section.title)
					.font(.sectionTitle)
					.foregroundStyle(Color.ink)
					.accessibilityAddTraits(.isHeader)
				Spacer()
				Text("^[\(section.dishes.count) dish](inflect: true)")
					.font(.secondary)
					.foregroundStyle(Color.inkSecondary)
			}
			.padding(.horizontal, Spacing.xSmall)

			dishGrid(section.dishes)
		}
	}

	/// Two columns of tiles. A course with an odd count shows its last dish
	/// wide, so no card sits alone in a row. At accessibility text sizes every
	/// card is wide, so a dish's name isn't broken in the middle of a word.
	private func dishGrid(_ dishes: [MenuDish]) -> some View {
		let pairedCount = dynamicTypeSize.isAccessibilitySize ? 0
			: dishes.count.isMultiple(of: 2) ? dishes.count : dishes.count - 1
		return VStack(spacing: Spacing.medium) {
			LazyVGrid(columns: [GridItem(.flexible(), spacing: Spacing.medium), GridItem(.flexible())], spacing: Spacing.medium) {
				ForEach(dishes.prefix(pairedCount)) { dish in
					DishCard(dish: dish)
				}
			}
			ForEach(dishes.dropFirst(pairedCount)) { dish in
				DishCard(dish: dish, layout: .wide)
			}
		}
		.animation(reduceMotion ? nil : .snappy, value: dishes)
	}
}
