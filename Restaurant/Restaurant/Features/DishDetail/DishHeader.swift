import SwiftUI

/// The dish's course, name and price. The price goes under a name too long to
/// share its line, and at the largest text sizes.
struct DishHeader: View {
	let dish: MenuDish

	@Environment(\.dynamicTypeSize) private var dynamicTypeSize

	var body: some View {
		VStack(alignment: .leading, spacing: Spacing.small) {
			if !dish.category.isEmpty {
				Text(verbatim: MenuDish.title(forCategory: dish.category))
					.eyebrowStyle(.brandText)
			}
			ViewThatFits(in: .horizontal) {
				if !dynamicTypeSize.isAccessibilitySize {
					HStack(alignment: .firstTextBaseline, spacing: Spacing.large) {
						title
						Spacer(minLength: 0)
						price
					}
				}
				VStack(alignment: .leading, spacing: Spacing.xSmall) {
					title
					price
				}
			}
		}
	}

	private var title: some View {
		LargeTitle(verbatim: dish.title)
			.foregroundStyle(Color.ink)
			.accessibilityAddTraits(.isHeader)
			.screenTitle()
			// Before the course above it, so the section opens on the dish's name.
			.accessibilitySortPriority(1)
	}

	private var price: some View {
		Text(dish.formattedPrice)
			.font(.sectionTitle)
			.monospacedDigit()
			.foregroundStyle(Color.brandText)
	}
}
