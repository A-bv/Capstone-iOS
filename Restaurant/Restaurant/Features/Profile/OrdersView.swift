import SwiftUI

/// Every order placed on this iPhone, newest first, each with its status,
/// a way to see it and a way to order it again.
struct OrdersView: View {
	@Environment(TrackingStore.self) private var tracker
	@Environment(AppModel.self) private var app
	@Environment(Router.self) private var router

	@State private var isTitleInBar = false
	@State private var reorderCount = 0
	/// The dishes the menu no longer has, said before the cart opens.
	@State private var missing: Missing?

	private struct Missing {
		let dishes: [String]
		/// The dishes that were added, or empty when none was.
		let added: [String]
	}

	var body: some View {
		ScrollView {
			VStack(alignment: .leading, spacing: Spacing.xLarge) {
				ScreenHeader(title: Route.orders.title, isScrolledAway: $isTitleInBar)

				if tracker.orders.isEmpty {
					ContentUnavailableView {
						Label("No orders yet", systemImage: "bag")
							.foregroundStyle(Color.ink)
					} description: {
						Text("Your orders and their receipts show up here.")
							.font(.body17)
							.foregroundStyle(Color.inkSecondary)
					} actions: {
						Button("Browse the menu") { router.popToRoot() }
							.buttonStyle(.primary)
					}
					.voiceOverSection()
					.padding(.top, Spacing.xxLarge)
				} else {
					ForEach(tracker.orders) { placed in
						OrderCard(order: placed) {
							orderAgain(placed)
						}
					}
				}
			}
			.padding(.horizontal, Spacing.large)
			.padding(.bottom, Spacing.xxLarge)
		}
		.background(GoldenHourBackground())
		.barTitle(Route.orders.title, isShown: isTitleInBar)
		.sensoryFeedback(.success, trigger: reorderCount)
		.tint(Color.brandText)
		// All in the title, and its button in ink: iOS's gray for a message, and
		// the page's tint on a button, can be too pale to read.
		.alert(
			"No longer on the menu, so not added to your order: \((missing?.dishes ?? []).formatted(.list(type: .and)))",
			isPresented: Binding(get: { missing != nil }, set: { if !$0 { missing = nil } }),
			presenting: missing
		) { missing in
			Button("OK") { openCart(with: missing.added) }
		}
		.tint(Color.ink)
	}

	private func orderAgain(_ placed: PlacedOrder) {
		let leftOut = app.orderAgain(placed)
		let added = placed.lines.map(\.dish.title).filter { !leftOut.contains($0) }
		if leftOut.isEmpty {
			openCart(with: added)
		} else {
			missing = Missing(dishes: leftOut, added: added)
		}
	}

	/// Shows the cart with the dishes just added, or stays here with none.
	private func openCart(with added: [String]) {
		guard !added.isEmpty else { return }
		reorderCount += 1
		router.showOrder()
		VoiceOver.announce(String(localized: "Added to your order: \(added.formatted(.list(type: .and)))"), after: .seconds(1))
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
					AdaptiveRow(stackedSpacing: Spacing.xSmall) { isStacked in
						Text(order.placedAt, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute())
							.font(.secondary)
							.foregroundStyle(Color.inkSecondary)
							// In full: the short "Mar." of Tuesday is heard as March in French.
							.accessibilityLabel(Text(order.placedAt, format: .dateTime.weekday(.wide).day().month(.wide).hour().minute()))
						if !isStacked { Spacer() }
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
						DisclosureChevron()
					}
				}
				.contentShape(Rectangle())
			}
			.buttonStyle(.plain)
			.accessibilityElement(children: .combine)
			.accessibilityInputLabels([Text(verbatim: order.dishSummary)])

			Button(action: onReorder) {
				Label("Order again", systemImage: "arrow.clockwise")
			}
			.buttonStyle(.surface)
			// Beyond, its one long word in French breaks in the middle.
			.dynamicTypeSize(...DynamicTypeSize.accessibility3)
			.accessibilityLabel(Text("Order again, \(order.dishSummary)"))
			.accessibilityInputLabels([Text("Order again")])
		}
		.voiceOverSection()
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
