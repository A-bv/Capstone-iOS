import SwiftUI

/// A dish on the menu: the photo is the card, with the name and price on a
/// panel at the bottom and, once the dish is in the order, how many at the
/// top. The card grows with its text at large type sizes.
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
			.accessibilityLabel(label(quantity: quantity))
			.accessibilityValue(showsDescription ? Text(verbatim: dish.description) : Text(verbatim: ""))
			// Voice Control takes the dish's name, without the price.
			.accessibilityInputLabels([Text(verbatim: dish.title), label(quantity: quantity)])
		}
		.frame(maxWidth: .infinity, minHeight: layout == .wide ? 228 : 216)
		.overlay(alignment: .topTrailing) {
			if quantity > 0 {
				countBadge(quantity)
					.padding(Spacing.small)
					.allowsHitTesting(false)
			}
		}
		.animation(.snappy, value: quantity)
		.clipShape(RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous))
		.contentShape(RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous))
		.overlay {
			RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous)
				.strokeBorder(Color.hairline, lineWidth: 1)
				.allowsHitTesting(false)
		}
		.cardShadow()
	}

	private var showsDescription: Bool { layout == .wide && !dish.description.isEmpty }

	private func label(quantity: Int) -> Text {
		let name = Text(verbatim: "\(dish.title), \(dish.formattedPrice)")
		guard quantity > 0 else { return name }
		return Text("\(name), \(quantity) in your order")
	}

	/// How many are in the order, read only: the dish's page is where its
	/// count is chosen, so the menu stays a menu.
	private func countBadge(_ quantity: Int) -> some View {
		Text(quantity, format: .number)
			.font(.body17Bold)
			.monospacedDigit()
			.foregroundStyle(.white)
			.frame(minWidth: 32, minHeight: 32)
			.padding(.horizontal, quantity > 9 ? Spacing.xSmall : 0)
			.background(Color.brand, in: Capsule())
			.overlay(Capsule().strokeBorder(Color.white.opacity(0.6), lineWidth: 1.5))
			.shadow(color: .black.opacity(0.25), radius: 8, y: 4)
			.contentTransition(.numericText(value: Double(quantity)))
			.transition(.scale(scale: 0.6, anchor: .topTrailing).combined(with: .opacity))
			.accessibilityHidden(true)
	}

	private var infoPanel: some View {
		VStack(alignment: .leading, spacing: Spacing.xSmall) {
			Text(dish.title)
				.font(.dishName)
				.foregroundStyle(Color.ink)
				.lineLimit(2)
				// A long word, such as "champignons", shrinks before it's cut.
				.minimumScaleFactor(0.8)
				.fixedSize(horizontal: false, vertical: true)
			if showsDescription {
				Text(dish.description)
					.font(.secondary)
					.foregroundStyle(Color.ink)
					.multilineTextAlignment(.leading)
					// Whole: the dish's page has another sentence.
					.fixedSize(horizontal: false, vertical: true)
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
