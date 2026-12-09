import SwiftUI

/// A dish on the menu: the photo is the card, with the name and price on a
/// panel at the bottom and the + button (or the stepper, once the dish is in
/// the order) at the top. The card grows with its text at large type sizes.
struct DishCard: View {
	enum Layout {
		/// Half the width, in a two-column grid.
		case tile
		/// Full width, for a course with one dish, or the last of an odd count.
		case wide
	}

	let dish: MenuDish
	var layout: Layout = .tile

	@Environment(OrderStore.self) private var order
	@Environment(Router.self) private var router

	var body: some View {
		let quantity = order.quantity(of: dish)

		ZStack(alignment: .bottom) {
			// The panel is part of the button, so a tap on the name opens the
			// dish too, and VoiceOver reads the card once, from its label.
			Button { router.presentedDish = dish } label: {
				ZStack(alignment: .bottom) {
					DishPhoto(url: dish.imageURL)
					infoPanel
				}
			}
			.buttonStyle(.plain)
			.accessibilityLabel(Text(verbatim: "\(dish.title), \(dish.formattedPrice)"))
			.accessibilityHint(Text("Shows the dish"))
		}
		.frame(maxWidth: .infinity, minHeight: layout == .wide ? 228 : 216)
		.overlay(alignment: .topTrailing) {
			control(quantity: quantity)
				.padding(Spacing.small)
		}
		.clipShape(RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous))
		.contentShape(RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous))
		.overlay {
			RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous)
				.strokeBorder(Color.hairline, lineWidth: 1)
				.allowsHitTesting(false)
		}
		.cardShadow()
		.sensoryFeedback(trigger: quantity) { old, new in
			new > old ? .increase : .decrease
		}
	}

	@ViewBuilder
	private func control(quantity: Int) -> some View {
		if quantity > 0 {
			QuantityStepper(
				name: dish.title,
				quantity: quantity,
				onDecrement: { order.removeOne(dish) },
				onIncrement: { order.add(dish) }
			)
			.shadow(color: .black.opacity(0.25), radius: 8, y: 4)
			.transition(.scale(scale: 0.6, anchor: .trailing).combined(with: .opacity))
		} else {
			// Solid olive, like the stepper it turns into, so it reads on a
			// light photo as well as on a dark one.
			Button {
				order.add(dish)
			} label: {
				Image(systemName: "plus")
					.font(.system(size: 18, weight: .bold))
					.foregroundStyle(.white)
					.frame(width: Metrics.controlSize, height: Metrics.controlSize)
					.background(Color.brand, in: Circle())
					.overlay(Circle().strokeBorder(Color.white.opacity(0.6), lineWidth: 1.5))
					.contentShape(Circle())
			}
			.buttonStyle(.plain)
			.shadow(color: .black.opacity(0.25), radius: 8, y: 4)
			.accessibilityLabel(Text("Add \(dish.title) to your order"))
			.transition(.scale(scale: 0.6, anchor: .trailing).combined(with: .opacity))
		}
	}

	private var infoPanel: some View {
		VStack(alignment: .leading, spacing: Spacing.xSmall) {
			Text(dish.title)
				.font(.dishName)
				.foregroundStyle(Color.ink)
				.lineLimit(2)
				.fixedSize(horizontal: false, vertical: true)
			if layout == .wide, !dish.description.isEmpty {
				Text(dish.description)
					.font(.secondary)
					.foregroundStyle(Color.inkSecondary)
					.lineLimit(2)
			}
			Text(dish.formattedPrice)
				.font(.body17Bold)
				.foregroundStyle(Color.ink)
		}
		.padding(.horizontal, Spacing.medium + 2)
		.padding(.vertical, Spacing.medium)
		.frame(maxWidth: .infinity, alignment: .leading)
		.glass(.panel, in: RoundedRectangle(cornerRadius: CornerRadius.panel, style: .continuous))
		.padding(Spacing.small)
	}
}
