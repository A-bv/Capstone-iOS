import SwiftUI

/// How many of a dish, and the button that adds them, with the extras ticked
/// on its page, to the order with the price. Floats at the bottom of the
/// dish's page.
struct DishAddBar: View {
	let dish: MenuDish
	let extras: [DishExtra]
	/// Called once the dish is in the order, to close its page.
	let onAdded: () -> Void

	@Environment(OrderStore.self) private var order
	@Environment(Router.self) private var router
	@Environment(\.dynamicTypeSize) private var dynamicTypeSize
	@State private var quantity = 1
	@State private var addedCount = 0

	/// One dish with the extras ticked.
	private var unitPrice: Decimal {
		OrderLine(dish: dish, quantity: 1, extras: extras).unitPrice
	}

	private var total: Decimal { unitPrice * Decimal(quantity) }

	var body: some View {
		// At the largest text sizes, the stepper above the button.
		let isStacked = dynamicTypeSize.putsBarsInPage
		let layout = isStacked
			? AnyLayout(VStackLayout(spacing: Spacing.small))
			: AnyLayout(HStackLayout(spacing: Spacing.small))

		layout {
			QuantityStepper(
				name: dish.title,
				quantity: quantity,
				unitPrice: unitPrice,
				minimum: 1,
				look: .onPill,
				onDecrement: { quantity -= 1 },
				onIncrement: { quantity += 1 }
			)
			.padding(2)
			// The stepper and the button are a section each, so VoiceOver's
			// Containers rotor stops on both: it skips a section in another.
			.floatingBar()

			Button {
				order.add(dish, quantity: quantity, extras: extras)
				// The last order's confirmation has no way back: this one
				// starts on the cart.
				if case .confirmation = router[.order].last { router[.order] = [] }
				addedCount += 1
				VoiceOver.announce(String(localized: "Added to your order: \(dish.title)"), after: .seconds(1))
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
			.accessibilityLabel(Text("Add, \(Money.format(total)), to your order"))
			// Voice Control takes the word on the button, without the price.
			.accessibilityInputLabels([Text("Add"), Text("Add, \(Money.format(total)), to your order")])
			.floatingBar()
		}
		.padding(Spacing.small)
		.glass(.pill, in: isStacked
			? AnyShape(RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous))
			: AnyShape(Capsule()))
		.cardShadow()
		.padding(.horizontal, Spacing.large)
		.padding(.bottom, Spacing.small)
		.animation(.snappy, value: total)
		.sensoryFeedback(.success, trigger: addedCount)
	}
}
