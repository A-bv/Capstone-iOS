import SwiftUI

/// One dish in the cart, with its line total and a stepper, then the
/// sauces and extras of its course to tick. Taking the last one out removes
/// the dish.
struct CartLineRow: View {
	let line: OrderLine
	@Environment(OrderStore.self) private var order
	@Environment(\.dynamicTypeSize) private var dynamicTypeSize

	private var options: [DishExtra] {
		DishExtra.options(forCategory: line.dish.category)
	}

	var body: some View {
		VStack(alignment: .leading, spacing: Spacing.small) {
			// At accessibility text sizes the stepper goes under the dish, so
			// the name keeps the row's width.
			let layout = dynamicTypeSize.isAccessibilitySize
				? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.small))
				: AnyLayout(HStackLayout(spacing: Spacing.medium))
			layout {
				dish
				stepper
			}
			.padding(Spacing.small)
			// One element for the whole row with VoiceOver: the name and price
			// beside the stepper would only be read twice.
			.replacedForVoiceOver {
				AdjustableControl.quantity(of: line.dish.title, line.quantity, unitPrice: line.unitPrice, minimum: 0) { order.setQuantity($0, of: line.id) }
			}

			extraRows
		}
		.sensoryFeedback(.selection, trigger: line.quantity)
		.sensoryFeedback(.selection, trigger: line.extras)
	}

	private var dish: some View {
		HStack(spacing: Spacing.medium) {
			DishPhoto(url: line.dish.imageURL)
				.frame(width: 56, height: 56)
				.clipShape(RoundedRectangle(cornerRadius: CornerRadius.thumbnail, style: .continuous))
				.accessibilityHidden(true)
			VStack(alignment: .leading, spacing: 2) {
				Text(verbatim: line.dish.title)
					.font(.dishName)
					.foregroundStyle(Color.ink)
					.lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
					.minimumScaleFactor(0.8)
				Text(Money.format(line.lineTotal))
					.font(.secondaryBold)
					.monospacedDigit()
					.foregroundStyle(Color.inkSecondary)
					.contentTransition(.numericText())
			}
			.frame(maxWidth: .infinity, alignment: .leading)
		}
	}

	private var stepper: some View {
		QuantityStepper(
			name: line.dish.title,
			quantity: line.quantity,
			unitPrice: line.unitPrice,
			look: .inline
		) { order.setQuantity($0, of: line.id) }
	}

	@ViewBuilder
	private var extraRows: some View {
		if !options.isEmpty {
			VStack(spacing: 0) {
				ForEach(options) { extra in
					Rectangle()
						.fill(Color.hairline)
						.frame(height: 1)
						.padding(.horizontal, Spacing.medium)
						.accessibilityHidden(true)
					ExtraOptionRow(extra: extra, isOn: line.extras.contains { $0.id == extra.id }) {
						withAnimation(.snappy) { order.toggleExtra(extra, in: line.id) }
					}
				}
			}
		}
	}
}

/// A sauce or an extra for one dish of the order, with its price and a check.
private struct ExtraOptionRow: View {
	let extra: DishExtra
	let isOn: Bool
	let toggle: () -> Void
	@Environment(\.dynamicTypeSize) private var dynamicTypeSize

	var body: some View {
		Button(action: toggle) {
			HStack(spacing: Spacing.medium) {
				// At accessibility text sizes the price goes under the name, so
				// neither breaks mid-word.
				let layout = dynamicTypeSize.isAccessibilitySize
					? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
					: AnyLayout(HStackLayout(spacing: Spacing.medium))
				layout {
					Text(verbatim: extra.name)
						.font(.body17)
						.foregroundStyle(Color.ink)
						.frame(maxWidth: .infinity, alignment: .leading)
					Text(extra.price == 0 ? String(localized: "Free") : "+\(Money.format(extra.price))")
						.font(.secondaryBold)
						.monospacedDigit()
						.foregroundStyle(Color.inkSecondary)
						.fixedSize()
				}
				Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
					.font(.title2)
					.foregroundStyle(isOn ? Color.brandText : Color.inkTertiary)
					.contentTransition(.symbolEffect(.replace))
			}
			.padding(.horizontal, Spacing.medium)
			.frame(minHeight: Metrics.minimumTapTarget + 4)
			.contentShape(Rectangle())
		}
		.buttonStyle(.plain)
		.accessibilityElement(children: .combine)
		.accessibilityInputLabels([Text(verbatim: extra.name)])
		.accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
	}
}
