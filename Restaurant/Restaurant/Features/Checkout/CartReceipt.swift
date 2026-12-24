import SwiftUI

/// What the order costs, line by line, before it is paid.
struct CartReceipt: View {
	@Environment(OrderStore.self) private var order

	var body: some View {
		let pricing = order.pricing
		let isDelivery = order.fulfillment == .delivery

		return VStack(alignment: .leading, spacing: Spacing.medium) {
			VStack(spacing: Spacing.medium) {
				MenuLine(title: subtotalTitle, price: Money.format(pricing.subtotal))
				if isDelivery {
					MenuLine(title: String(localized: "Delivery fee"), price: Money.format(pricing.deliveryFee))
				}
				MenuLine(title: String(localized: "Taxes"), price: Money.format(pricing.taxes))
				if isDelivery {
					MenuLine(title: String(localized: "Courier tip"), price: Money.format(pricing.tip))
				}
				Rectangle().fill(Color.hairline).frame(height: 1).accessibilityHidden(true)
				MenuLine(title: String(localized: "Total"), price: Money.format(pricing.total), titleFont: .dishName)
					// The section opens on the total, then what it's made of.
					.accessibilitySortPriority(1)
			}
			.padding(Spacing.large)
			.background(Color.surface, in: RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous))
			.overlay(RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous).strokeBorder(Color.hairline))

			Text("The delivery fee, taxes and tip are example values. Payment is simulated in this demo: no money moves.")
				.font(.secondary)
				.foregroundStyle(Color.inkSecondary)
				.fixedSize(horizontal: false, vertical: true)
				.padding(.horizontal, Spacing.xSmall)
		}
		.voiceOverSection()
	}

	private var subtotalTitle: String {
		let items = AttributedString(localized: "^[\(order.itemCount) item](inflect: true)")
		return String(localized: "Subtotal · \(String(items.characters))")
	}
}
