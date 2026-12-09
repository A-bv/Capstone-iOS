import SwiftUI

/// How many of a dish, and the button that adds them to the order with the
/// price. From iOS 26.1 it sits in the tab bar's accessory slot, in the tab
/// bar's own glass, so the two read as one bar; before, it floats at the
/// bottom of the dish's page.
struct DishAddBar: View {
	enum Placement {
		/// Above the tab bar, in the system's glass.
		case tabAccessory
		/// At the bottom of the dish's page, on its own dark pill.
		case page
	}

	/// Whether this iOS shows the bar in the tab bar's accessory slot.
	static var isTabAccessory: Bool {
		if #available(iOS 26.1, *) { return true }
		return false
	}

	let dish: MenuDish
	let placement: Placement
	/// Called once the dish is in the order, to close its page.
	let onAdded: () -> Void

	@Environment(OrderStore.self) private var order
	@State private var quantity = 1
	@State private var addedCount = 0

	private var total: Decimal { dish.priceValue * Decimal(quantity) }

	var body: some View {
		HStack(spacing: Spacing.small) {
			QuantityStepper(
				name: dish.title,
				quantity: quantity,
				minimum: 1,
				look: placement == .page ? .onPill : .inline,
				onDecrement: { quantity -= 1 },
				onIncrement: { quantity += 1 }
			)
			.padding(2)

			Button {
				order.add(dish, quantity: quantity)
				addedCount += 1
				onAdded()
			} label: {
				// Short, so it stays on one line in every language: the
				// stepper already says how many. At the largest text sizes
				// it may take a second line rather than cut the price.
				Text("Add · \(Money.format(total))")
					.lineLimit(2)
					.minimumScaleFactor(0.85)
					.multilineTextAlignment(.center)
					.contentTransition(.numericText())
			}
			.buttonStyle(.primary)
			.accessibilityLabel(Text("Add to order, \(Money.format(total))"))
		}
		.modifier(PlacementStyle(placement: placement))
		.animation(.snappy, value: total)
		.sensoryFeedback(.success, trigger: addedCount)
	}
}

private struct PlacementStyle: ViewModifier {
	let placement: DishAddBar.Placement

	func body(content: Content) -> some View {
		switch placement {
		case .tabAccessory:
			content
				.padding(.horizontal, Spacing.xSmall)
				.padding(.vertical, Spacing.xSmall)
		case .page:
			content
				.padding(Spacing.small)
				.glass(.pill)
				.cardShadow()
				.padding(.horizontal, Spacing.large)
				.padding(.bottom, Spacing.small)
		}
	}
}
