import SwiftUI

/// Right after payment: the order is in, when it should arrive, what was
/// paid, and the way to follow it. It replaces the cart, so there's no back
/// button, only "Back to the menu".
struct ConfirmationView: View {
	let orderID: PlacedOrder.ID

	@Environment(TrackingStore.self) private var tracker
	@Environment(Router.self) private var router
	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	@Environment(\.verticalSizeClass) private var verticalSizeClass
	@State private var hasAppeared = false
	@State private var visibleHeight: CGFloat = 0

	var body: some View {
		Group {
			if let order = tracker.order(orderID) {
				content(for: order)
			} else {
				ContentUnavailableView("Order not found", systemImage: "bag")
			}
		}
		.background(GoldenHourBackground())
		.navigationBarBackButtonHidden()
		.toolbar(.hidden, for: .navigationBar)
		.sensoryFeedback(.success, trigger: hasAppeared)
		.onAppear {
			withAnimation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.6)) {
				hasAppeared = true
			}
		}
	}

	private func content(for order: PlacedOrder) -> some View {
		ScrollView {
			VStack(spacing: Spacing.large) {
				badge

				VStack(spacing: Spacing.small) {
					Text("Thank you!")
						.eyebrowStyle(.brandText)
						.spokenAsWritten("Thank you!")
					Text(Route.confirmation(orderID).title)
						.font(.display)
						.limitedToWholeWords()
						.foregroundStyle(Color.ink)
						// VoiceOver opens the screen here: it says when, too.
						.accessibilityLabel(Text(Route.confirmation(orderID).title) + Text(verbatim: ", ") + arrival(for: order))
						.accessibilityAddTraits(.isHeader)
						.screenTitle()
					arrival(for: order)
						.font(.body17)
						.foregroundStyle(Color.inkSecondary)
						.accessibilityHidden(true)
				}
				.multilineTextAlignment(.center)
				.voiceOverSection()

				summary(for: order)
					.voiceOverSection()
			}
			.padding(.horizontal, Spacing.large)
			.padding(.vertical, Spacing.xLarge)
			.endingWithBar { buttons(for: order) }
			// Centered between the top and the buttons, not stuck to the top.
			.filling(visibleHeight)
		}
		.scrollBounceBehavior(.basedOnSize)
		.measuredHeight($visibleHeight)
		.bottomBar { buttons(for: order) }
	}

	private func buttons(for order: PlacedOrder) -> some View {
		BottomButtons {
			Button("Track your order") { router.showTracking(for: order.id) }
				.buttonStyle(.primary)
				.floatingBar()
			Button("Back to the menu") { router.popToRoot() }
				.buttonStyle(.surface)
				.floatingBar()
		}
	}

	/// A lemon check on an olive disc, which springs in.
	/// Smaller on an iPhone on its side, so the arrival time shows.
	private var badge: some View {
		let size: CGFloat = verticalSizeClass == .compact ? 52 : 100
		return Image(systemName: "checkmark")
			.font(.system(size: size * 0.44, weight: .bold))
			.foregroundStyle(Color.lemon)
			.frame(width: size, height: size)
			.background {
				Circle().fill(
					RadialGradient(
						colors: [Color.sage, Color.brand, Color.brandDeep],
						center: UnitPoint(x: 0.3, y: 0.25),
						startRadius: 0,
						endRadius: size * 0.92
					)
				)
			}
			.shadow(color: Color.brand.opacity(0.35), radius: 24, y: 12)
			.scaleEffect(hasAppeared ? 1 : 0.5)
			.opacity(hasAppeared ? 1 : 0)
			.accessibilityHidden(true)
	}

	private func arrival(for order: PlacedOrder) -> Text {
		let time = Text(order.estimatedArrival, format: .dateTime.hour().minute()).bold().foregroundStyle(Color.ink)
		return order.fulfillment == .delivery
			? Text("Arriving around \(time)")
			: Text("Ready to collect around \(time)")
	}

	private func summary(for order: PlacedOrder) -> some View {
		VStack(alignment: .leading, spacing: Spacing.small) {
			Text("^[\(order.itemCount) item](inflect: true) · \(Money.format(order.pricing.total))")
				.font(.dishName)
				.foregroundStyle(Color.ink)
			Text("\(order.paymentMethod.title) · Order #\(order.number.formatted(.number.grouping(.never)))")
				.font(.secondaryBold)
				.foregroundStyle(Color.inkSecondary)
				.accessibilityLabel(Text("\(order.paymentMethod.spokenTitle) · Order #\(order.number.formatted(.number.grouping(.never)))"))
			Text(verbatim: order.address ?? String(localized: "Pick up at Little Lemon, Chicago"))
				.font(.secondary)
				.foregroundStyle(Color.inkSecondary)
			Text("Your receipt is in Profile, under Order history.")
				.font(.secondary)
				.foregroundStyle(Color.inkSecondary)
				.padding(.top, Spacing.xSmall)
		}
		.frame(maxWidth: .infinity, alignment: .leading)
		.padding(Spacing.large)
		.background(Color.surface, in: RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous))
		.overlay(RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous).strokeBorder(Color.hairline))
		.accessibilityElement(children: .combine)
	}
}
