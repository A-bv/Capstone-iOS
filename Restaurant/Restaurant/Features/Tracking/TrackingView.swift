import SwiftUI

/// A paid order on its way: when it should arrive, the four steps with the
/// time each was reached, where it goes and what was paid, with help and,
/// once it's delivered, a way to rate it.
struct TrackingView: View {
	let orderID: PlacedOrder.ID

	@Environment(OrderTracker.self) private var tracker
	@Environment(FeedbackStore.self) private var feedback
	@Environment(Router.self) private var router

	@State private var isTitleInBar = false
	@State private var isShowingReceipt = false
	@State private var isShowingHelp = false

	var body: some View {
		Group {
			if let order = tracker.order(orderID) {
				content(for: order)
			} else {
				ContentUnavailableView("Order not found", systemImage: "bag")
			}
		}
		.background(GoldenHourBackground())
		.barTitle(Route.tracking(orderID).title, isShown: isTitleInBar)
	}

	private func content(for order: PlacedOrder) -> some View {
		ScrollView {
			VStack(alignment: .leading, spacing: Spacing.xLarge) {
				ScreenHeader(title: Route.tracking(orderID).title, subtitle: "Order #\(order.number.formatted(.number.grouping(.never)))", isScrolledAway: $isTitleInBar)
				StatusCard(order: order, isRated: feedback.hasFeedback(for: order.id))
					.voiceOverSection()
				Timeline(order: order)
					.voiceOverSection()
				details(for: order)
					.voiceOverSection()
			}
			.padding(.horizontal, Spacing.large)
			.padding(.bottom, Spacing.xxLarge)
		}
		.safeAreaInset(edge: .bottom) {
			VStack(spacing: 0) {
				VStack(spacing: Spacing.small) {
					if order.status == .delivered, !order.isCancelled, !feedback.hasFeedback(for: order.id) {
						Button("Rate your order") { router.push(.rate(order.id)) }
							.buttonStyle(.primary)
							.floatingBar()
					}
					Button {
						isShowingHelp = true
					} label: {
						Label("Get help with this order", systemImage: "questionmark.bubble")
							.frame(maxWidth: .infinity)
					}
					.buttonStyle(.surface)
					.floatingBar()
				}
				.padding(.horizontal, Spacing.large)
				.padding(.bottom, Spacing.small)
			}
			.bottomBarBackdrop()
		}
		.sheet(isPresented: $isShowingReceipt) {
			ReceiptSheet(order: order)
		}
		.sheet(isPresented: $isShowingHelp) {
			HelpSheet(order: order)
		}
		.sensoryFeedback(.success, trigger: order.status) { _, status in status == .delivered }
		.sensoryFeedback(.impact(weight: .light), trigger: order.status) { _, status in status != .delivered }
	}

	private func details(for order: PlacedOrder) -> some View {
		VStack(alignment: .leading, spacing: Spacing.medium) {
			VStack(alignment: .leading, spacing: 2) {
				Text(placeCaption(for: order))
					.eyebrowStyle()
				Text(verbatim: order.address ?? "Little Lemon, Chicago")
					.font(.body17Semibold)
					.foregroundStyle(Color.ink)
			}
			.accessibilityElement(children: .combine)
			Rectangle().fill(Color.hairline).frame(height: 1).accessibilityHidden(true)
			VStack(alignment: .leading, spacing: Spacing.xSmall) {
				VStack(alignment: .leading, spacing: Spacing.xSmall) {
					Text("^[\(order.itemCount) item](inflect: true) · \(Money.format(order.pricing.total))")
						.font(.dishName)
						.foregroundStyle(Color.ink)
					Text(verbatim: order.dishSummary)
						.font(.secondary)
						.foregroundStyle(Color.inkSecondary)
				}
				.accessibilityElement(children: .combine)
				Button {
					isShowingReceipt = true
				} label: {
					(Text("Paid with \(order.paymentMethod.title) · ")
						.foregroundStyle(Color.inkSecondary)
					+ Text("View receipt")
						.foregroundStyle(Color.brandText)
						.underline())
						.multilineTextAlignment(.leading)
						.padding(.vertical, 14)
						.contentShape(Rectangle())
				}
				.font(.secondaryBold)
				.buttonStyle(.plain)
				// The target is taller than the line: the text stays in place.
				.padding(.vertical, -14)
				.accessibilityLabel(Text("View the receipt, paid with \(order.paymentMethod.spokenTitle)"))
				.accessibilityInputLabels([Text("View receipt")])
			}
		}
		.frame(maxWidth: .infinity, alignment: .leading)
		.padding(Spacing.large)
		.background(Color.surface, in: RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous))
		.overlay(RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous).strokeBorder(Color.hairline))
	}

	private func placeCaption(for order: PlacedOrder) -> LocalizedStringKey {
		switch (order.fulfillment, order.status == .delivered && !order.isCancelled) {
		case (.delivery, false): "Delivering to"
		case (.delivery, true): "Delivered to"
		case (.pickup, false): "Pick up at"
		case (.pickup, true): "Picked up from"
		}
	}
}

// MARK: - Status

/// The arrival time in large type and one sentence on where the order is.
private struct StatusCard: View {
	let order: PlacedOrder
	let isRated: Bool

	var body: some View {
		VStack(alignment: .leading, spacing: Spacing.xSmall) {
			if order.isCancelled {
				Text("Cancelled")
					.eyebrowStyle(Color.white.opacity(0.9))
				Text("This order was cancelled before the kitchen started on it.")
					.font(.body17)
					.foregroundStyle(Color.white.opacity(0.9))
			} else if order.isFinished {
				Text(order.fulfillment == .delivery ? "Delivered at" : "Picked up at")
					.eyebrowStyle(Color.white.opacity(0.9))
				time(order.date(of: .delivered) ?? order.estimatedArrival)
				Text(isRated ? "Enjoy your meal, and thanks for your rating!" : "Enjoy your meal!")
					.font(.body17)
					.foregroundStyle(Color.white.opacity(0.9))
			} else {
				// Waiting at the counter: when it got there, not the estimate.
				let readyAt = order.readySince
				Text(readyAt != nil ? "Ready since" : order.fulfillment == .delivery ? "Arriving around" : "Ready around")
					.eyebrowStyle(Color.white.opacity(0.9))
				time(readyAt ?? order.estimatedArrival)
				Text(sentence)
					.font(.body17)
					.foregroundStyle(Color.white.opacity(0.9))
					.fixedSize(horizontal: false, vertical: true)
			}
		}
		.frame(maxWidth: .infinity, alignment: .leading)
		.padding(Spacing.xLarge)
		.background {
			RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous)
				.fill(LinearGradient(colors: [Color.brand, Color.brandDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
		}
		.cardShadow()
		.accessibilityElement(children: .combine)
		.animation(.snappy, value: order.status)
	}

	private func time(_ date: Date) -> some View {
		Text(date, format: .dateTime.hour().minute())
			.font(.display)
			.limitedToFirstAccessibilitySize()
			.foregroundStyle(Color.lemon)
			.contentTransition(.numericText())
	}

	private var sentence: String {
		switch (order.status, order.fulfillment) {
		case (.confirmed, _): String(localized: "The kitchen has your order.")
		case (.preparing, _): String(localized: "Your dishes are being prepared.")
		case (.onTheWay, .delivery): String(localized: "Your order is on its way.")
		case (.onTheWay, .pickup): String(localized: "Your order is waiting at the counter.")
		case (.delivered, _): ""
		}
	}
}

// MARK: - Timeline

/// The four steps, reached ones with their time, the current one pulsing.
private struct Timeline: View {
	let order: PlacedOrder

	var body: some View {
		VStack(alignment: .leading, spacing: 0) {
			ForEach(OrderStatus.allCases, id: \.self) { step in
				TimelineRow(
					title: step.title(for: order.fulfillment),
					time: order.date(of: step),
					state: state(of: step),
					isLast: step == OrderStatus.allCases.last,
					isCancelled: order.isCancelled
				)
			}
		}
		.padding(Spacing.large)
		.background(Color.surface, in: RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous))
		.overlay(RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous).strokeBorder(Color.hairline))
		.animation(.snappy, value: order.status)
	}

	private func state(of step: OrderStatus) -> TimelineRow.State {
		if order.isCancelled { return step == .confirmed ? .done : .upcoming }
		if step < order.status || (step == order.status && order.isFinished) { return .done }
		return step == order.status ? .current : .upcoming
	}
}

private struct TimelineRow: View {
	enum State { case done, current, upcoming }

	let title: String
	let time: Date?
	let state: State
	let isLast: Bool
	var isCancelled = false

	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	@Environment(\.colorSchemeContrast) private var contrast
	@Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
	@SwiftUI.State private var isPulsing = false

	var body: some View {
		HStack(alignment: .top, spacing: Spacing.medium) {
			VStack(spacing: 0) {
				dot
				if !isLast {
					Rectangle()
						.fill(state == .done ? Color.brand : Color.hairline)
						.frame(width: 2)
						.frame(minHeight: 28, maxHeight: .infinity)
				}
			}
			.frame(width: 24)
			// The state is in the value; the checkmark alone reads as "selected".
			.accessibilityHidden(true)

			AdaptiveRow(alignment: .firstTextBaseline) { isStacked in
				Text(verbatim: title)
					.font(state == .upcoming ? .body17 : .body17Semibold)
					.foregroundStyle(state == .upcoming ? Color.inkSecondary : Color.ink)
				if !isStacked { Spacer() }
				if let time, state != .upcoming {
					Text(time, format: .dateTime.hour().minute())
						.font(.secondary)
						.monospacedDigit()
						.foregroundStyle(Color.inkSecondary)
				}
			}
			.frame(maxWidth: .infinity, alignment: .leading)
			.padding(.bottom, isLast ? 0 : Spacing.large)
		}
		.accessibilityElement(children: .combine)
		.accessibilityValue(Text(accessibilityState))
	}

	@ViewBuilder
	private var dot: some View {
		switch state {
		case .done:
			Image(systemName: "checkmark")
				.font(.system(size: 11, weight: .heavy))
				.foregroundStyle(.white)
				.frame(width: 24, height: 24)
				.background(Color.brand, in: Circle())
		case .current:
			Circle()
				.fill(Color.lemon)
				.frame(width: 14, height: 14)
				.overlay {
					if contrast == .increased || differentiateWithoutColor {
						Circle().strokeBorder(Color.brandText, lineWidth: 1.5)
					}
				}
				.background {
					Circle()
						.fill(Color.lemon.opacity(0.35))
						.scaleEffect(isPulsing ? 1.9 : 1)
						.opacity(isPulsing ? 0 : 1)
				}
				.frame(width: 24, height: 24)
				.onAppear {
					guard !reduceMotion else { return }
					withAnimation(.easeOut(duration: 1.2).repeatForever(autoreverses: false)) {
						isPulsing = true
					}
				}
		case .upcoming:
			Circle()
				.strokeBorder(Color.inkTertiary, lineWidth: 2)
				.frame(width: 24, height: 24)
		}
	}

	private var accessibilityState: String {
		switch state {
		case .done: String(localized: "Completed")
		case .current: String(localized: "In progress")
		case .upcoming: isCancelled ? String(localized: "Cancelled") : String(localized: "Coming up")
		}
	}
}
