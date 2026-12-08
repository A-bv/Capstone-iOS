import SwiftUI

/// Every order placed on this iPhone, newest first, each with its status,
/// a way to see it and a way to order it again.
struct OrdersView: View {
	@Environment(OrderTracker.self) private var tracker
	@Environment(OrderStore.self) private var order
	@Environment(Router.self) private var router

	@State private var isTitleInBar = false
	@State private var reorderCount = 0

	var body: some View {
		ScrollView {
			VStack(alignment: .leading, spacing: Spacing.xLarge) {
				ScreenHeader(title: "Order history", isScrolledAway: $isTitleInBar)

				if tracker.orders.isEmpty {
					ContentUnavailableView {
						Label("No orders yet", systemImage: "bag")
					} description: {
						Text("Your orders and their receipts show up here.")
					} actions: {
						Button("Browse the menu") { router.popToRoot() }
							.buttonStyle(.primary)
					}
					.padding(.top, Spacing.xxLarge)
				} else {
					ForEach(tracker.orders) { placed in
						OrderCard(order: placed) {
							order.reorder(placed.lines)
							reorderCount += 1
							router.showOrder()
						}
					}
				}
			}
			.padding(.horizontal, Spacing.large)
			.padding(.bottom, Spacing.xxLarge)
		}
		.background(GoldenHourBackground())
		.barTitle("Order history", isShown: isTitleInBar)
		.sensoryFeedback(.success, trigger: reorderCount)
	}
}

/// One past order: when, its status, what was in it and what it cost.
private struct OrderCard: View {
	let order: PlacedOrder
	let onReorder: () -> Void

	var body: some View {
		VStack(alignment: .leading, spacing: Spacing.medium) {
			NavigationLink(value: Route.tracking(order.id)) {
				VStack(alignment: .leading, spacing: Spacing.xSmall) {
					HStack {
						Text(order.placedAt, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute())
							.font(.secondary)
							.foregroundStyle(Color.inkSecondary)
						Spacer()
						StatusChip(order: order)
					}
					Text(verbatim: order.dishSummary)
						.font(.dishName)
						.foregroundStyle(Color.ink)
						.multilineTextAlignment(.leading)
						.fixedSize(horizontal: false, vertical: true)
					HStack {
						Text("^[\(order.itemCount) item](inflect: true) · \(Money.format(order.pricing.total))")
							.font(.secondaryBold)
							.foregroundStyle(Color.inkSecondary)
						Spacer()
						Image(systemName: "chevron.right")
							.font(.system(size: 14, weight: .bold))
							.foregroundStyle(Color.inkTertiary)
							.accessibilityHidden(true)
					}
				}
				.contentShape(Rectangle())
			}
			.buttonStyle(.plain)
			.accessibilityElement(children: .combine)
			.accessibilityHint(Text("Shows the order and its receipt"))

			Button(action: onReorder) {
				Label("Order again", systemImage: "arrow.clockwise")
			}
			.buttonStyle(.surface)
			.accessibilityLabel(Text("Order \(order.dishSummary) again"))
		}
		.padding(Spacing.large)
		.background(Color.surface.opacity(0.6), in: RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous))
		.overlay(RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous).strokeBorder(Color.hairline))
	}
}

/// "On the way", "Delivered" or "Cancelled", in a small capsule.
private struct StatusChip: View {
	let order: PlacedOrder

	var body: some View {
		Text(verbatim: title)
			.font(.secondaryBold)
			.foregroundStyle(foreground)
			.padding(.horizontal, Spacing.small + 2)
			.padding(.vertical, 3)
			.background(background, in: Capsule())
	}

	private var title: String {
		order.isCancelled ? String(localized: "Cancelled") : order.status.title(for: order.fulfillment)
	}

	private var foreground: Color {
		if order.isCancelled { return .destructive }
		return order.isFinished ? .brandText : .lemonInk
	}

	private var background: Color {
		if order.isCancelled { return .destructive.opacity(0.12) }
		return order.isFinished ? .brand.opacity(0.12) : .lemon
	}
}
