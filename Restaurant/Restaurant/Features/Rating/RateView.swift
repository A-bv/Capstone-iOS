import SwiftUI

/// After delivery: one to five lemons, what stood out and a word for the
/// kitchen. Only the lemons are needed to send.
struct RateView: View {
	let orderID: PlacedOrder.ID

	@Environment(OrderTracker.self) private var tracker
	@Environment(FeedbackStore.self) private var feedback
	@Environment(\.dismiss) private var dismiss

	@State private var rating = 0
	@State private var highlights: Set<Feedback.Highlight> = []
	@State private var note = ""
	@State private var sentCount = 0

	var body: some View {
		ScrollView {
			VStack(alignment: .leading, spacing: Spacing.large) {
				header
				lemons
				highlightChips
				noteField
			}
			.padding(.horizontal, Spacing.large)
		}
		.scrollBounceBehavior(.basedOnSize)
		.scrollDismissesKeyboard(.interactively)
		.background(GoldenHourBackground())
		.navigationBarTitleDisplayMode(.inline)
		.safeAreaInset(edge: .bottom) {
			VStack(spacing: 0) {
				Button("Send feedback", action: send)
					.buttonStyle(.primary)
					.disabled(rating == 0)
					.padding(.horizontal, Spacing.large)
					.padding(.bottom, Spacing.small)
			}
			.floatingBar()
			.bottomBarBackdrop()
		}
		.sensoryFeedback(.selection, trigger: rating)
		.sensoryFeedback(.success, trigger: sentCount)
	}

	private var order: PlacedOrder? { tracker.order(orderID) }

	private var header: some View {
		VStack(alignment: .leading, spacing: Spacing.xSmall) {
			if let order {
				Text(subtitle(for: order))
					.font(.secondary)
					.foregroundStyle(Color.inkSecondary)
			}
			Text("How was dinner?")
				.font(.sectionTitle)
				.foregroundStyle(Color.ink)
				.accessibilityAddTraits(.isHeader)
		}
		.padding(.horizontal, Spacing.xSmall)
	}

	private func subtitle(for order: PlacedOrder) -> String {
		let number = order.number.formatted(.number.grouping(.never))
		guard let delivered = order.date(of: .delivered) else { return String(localized: "Order #\(number)") }
		let time = delivered.formatted(.dateTime.hour().minute())
		return order.fulfillment == .delivery
			? String(localized: "Order #\(number) · Delivered at \(time)")
			: String(localized: "Order #\(number) · Picked up at \(time)")
	}

	// MARK: - Lemons

	private var lemons: some View {
		VStack(spacing: Spacing.small) {
			HStack(spacing: 0) {
				ForEach(1...5, id: \.self) { value in
					Button {
						withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { rating = value }
					} label: {
						Image("LemonMark")
							.resizable()
							.scaledToFit()
							.frame(height: 40)
							.saturation(rating >= value ? 1 : 0)
							.opacity(rating >= value ? 1 : 0.35)
							.scaleEffect(rating == value ? 1.18 : 1)
							.frame(maxWidth: .infinity, minHeight: 56)
							.contentShape(Rectangle())
					}
					.buttonStyle(.plain)
				}
			}
			.accessibilityElement(children: .ignore)
			.accessibilityLabel(Text("Rating"))
			.accessibilityValue(rating == 0 ? Text("Not rated") : Text("\(rating) out of 5 lemons"))
			// On an iPhone, swiping only changed the rating after a double tap.
			.accessibilityHint(Text("Double-tap, then swipe up or down with one finger to rate."))
			.accessibilityAdjustableAction { direction in
				switch direction {
				case .increment: rating = min(5, rating + 1)
				case .decrement: rating = max(1, rating - 1)
				@unknown default: break
				}
			}

			Text(caption)
				.font(.body17Semibold)
				.foregroundStyle(rating == 0 ? Color.inkSecondary : Color.brandText)
				.contentTransition(.opacity)
				.accessibilityHidden(true)
		}
		.padding(.vertical, Spacing.medium)
		.frame(maxWidth: .infinity)
		.background(Color.surface, in: RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous))
		.overlay(RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous).strokeBorder(Color.hairline))
	}

	private var caption: String {
		switch rating {
		case 1: String(localized: "Not great")
		case 2: String(localized: "Could be better")
		case 3: String(localized: "Good")
		case 4: String(localized: "Very good")
		case 5: String(localized: "Loved it")
		default: String(localized: "Tap a lemon to rate")
		}
	}

	// MARK: - Highlights

	private var highlightChips: some View {
		VStack(alignment: .leading, spacing: Spacing.small) {
			SectionCaption("What stood out?")
			FlowLayout {
				ForEach(availableHighlights) { highlight in
					let isOn = highlights.contains(highlight)
					Button {
						if isOn { highlights.remove(highlight) } else { highlights.insert(highlight) }
					} label: {
						Text(verbatim: highlight.title)
							.font(.body17Semibold)
							.foregroundStyle(isOn ? Color.white : Color.ink)
							.padding(.horizontal, Spacing.large)
							.frame(minHeight: Metrics.minimumTapTarget)
							.background(isOn ? Color.brand : Color.surface, in: Capsule())
							.overlay(Capsule().strokeBorder(isOn ? Color.clear : Color.hairline))
					}
					.buttonStyle(.plain)
					.accessibilityAddTraits(isOn ? .isSelected : [])
					.sensoryFeedback(.selection, trigger: isOn)
				}
			}
		}
	}

	/// A picked-up order had no delivery to praise.
	private var availableHighlights: [Feedback.Highlight] {
		order?.fulfillment == .pickup ? Feedback.Highlight.allCases.filter { $0 != .delivery } : Feedback.Highlight.allCases
	}

	// MARK: - Note

	private var noteField: some View {
		VStack(alignment: .leading, spacing: Spacing.small) {
			SectionCaption("A word for the kitchen")
			TextField("A word for the kitchen", text: $note, prompt: Text("Something missing or wrong?"), axis: .vertical)
				.lineLimit(2...6)
				.font(.body17)
				.foregroundStyle(Color.ink)
				.padding(.horizontal, Spacing.large + Spacing.xSmall)
				.padding(.vertical, Spacing.medium + 2)
				.background(Color.surface, in: RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous))
				.overlay(RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous).strokeBorder(Color.hairline))
				// With a prompt, the title isn't read at all (see the cart's note).
				.accessibilityLabel(Text("A word for the kitchen"))
		}
	}

	private func send() {
		guard rating > 0 else { return }
		feedback.submit(Feedback(
			orderID: orderID,
			rating: rating,
			highlights: highlights,
			note: note.trimmingCharacters(in: .whitespacesAndNewlines),
			date: .now
		))
		sentCount += 1
		dismiss()
	}
}
