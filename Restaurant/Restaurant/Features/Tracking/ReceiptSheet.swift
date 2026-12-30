import SwiftUI

/// What was ordered and paid, line by line, like the printed receipt.
struct ReceiptSheet: View {
	let order: PlacedOrder
	@Environment(\.dismiss) private var dismiss

	var body: some View {
		NavigationStack {
			ScrollView {
				VStack(alignment: .leading, spacing: Spacing.xLarge) {
					header
					lines
					paymentNote
				}
				// One subject, one section: nothing here has a title of its own.
				.voiceOverSection()
				.padding(Spacing.xLarge)
			}
			.background(Color.groundTop)
			.toolbar {
				ToolbarItem(placement: .confirmationAction) {
					Button("Done") { dismiss() }
				}
			}
		}
	}

	private var header: some View {
		VStack(alignment: .leading, spacing: Spacing.xSmall) {
			Text("Receipt")
				.font(.sectionTitle)
				.foregroundStyle(Color.ink)
				.accessibilityAddTraits(.isHeader)
				.screenTitle()
			Text("Order #\(order.number.formatted(.number.grouping(.never))) · \(order.placedAt.formatted(date: .abbreviated, time: .shortened))")
				.font(.secondary)
				.foregroundStyle(Color.inkSecondary)
		}
	}

	/// The dishes, the fees and the total.
	private var lines: some View {
		VStack(spacing: Spacing.medium) {
			ForEach(order.lines) { line in
				MenuLine(title: [("\(line.quantity) × \(line.dish.title)"), line.extrasSummary].compactMap { $0 }.joined(separator: " · "), price: Money.format(line.lineTotal))
			}
			Rectangle().fill(Color.hairline).frame(height: 1).accessibilityHidden(true)
			MenuLine(title: String(localized: "Subtotal"), price: Money.format(order.pricing.subtotal))
			if order.fulfillment == .delivery {
				MenuLine(title: String(localized: "Delivery fee"), price: Money.format(order.pricing.deliveryFee))
			}
			MenuLine(title: String(localized: "Taxes"), price: Money.format(order.pricing.taxes))
			if order.fulfillment == .delivery {
				MenuLine(title: String(localized: "Courier tip"), price: Money.format(order.pricing.tip))
			}
			Rectangle().fill(Color.hairline).frame(height: 1).accessibilityHidden(true)
			MenuLine(title: String(localized: "Total"), price: Money.format(order.pricing.total), titleFont: .dishName)
		}
		.padding(Spacing.large)
		.background(Color.surface, in: RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous))
		.overlay(RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous).strokeBorder(Color.hairline))
	}

	private var paymentNote: some View {
		Text("Paid with \(order.paymentMethod.title). Payment is simulated in this demo: no money moved.")
			.font(.secondary)
			.foregroundStyle(Color.inkSecondary)
			.fixedSize(horizontal: false, vertical: true)
			.accessibilityLabel(Text("Paid with \(order.paymentMethod.spokenTitle). Payment is simulated in this demo: no money moved."))
	}
}
