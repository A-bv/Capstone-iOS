import SwiftUI

/// After delivery: one to five lemons, what stood out and a word for the
/// kitchen. Only the lemons are needed to send.
struct RateView: View {
	let orderID: PlacedOrder.ID

	@Environment(TrackingStore.self) private var tracker
	@Environment(FeedbackStore.self) private var feedback
	@Environment(\.dismiss) private var dismiss

	@State private var rating = 0
	@State private var highlights: Set<Feedback.Highlight> = []
	@State private var note = ""
	@State private var sentCount = 0
	@FocusState private var isNoteFocused: Bool
	@Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn

	var body: some View {
		ScrollView {
			VStack(alignment: .leading, spacing: Spacing.large) {
				header
					.voiceOverSection()
				lemons
				highlightChips
					.voiceOverSection()
				noteField
					.voiceOverSection()
			}
			.padding(.horizontal, Spacing.large)
			.padding(.bottom, Spacing.large)
			.endingWithBar { sendBar }
		}
		.scrollBounceBehavior(.basedOnSize)
		.scrollDismissesKeyboard(.interactively)
		.background(GoldenHourBackground())
		.navigationBarTitleDisplayMode(.inline)
		.bottomBar { sendBar }
		.sensoryFeedback(.selection, trigger: rating)
		.sensoryFeedback(.success, trigger: sentCount)
	}

	private var sendBar: some View {
		BottomButtons {
			Button("Send feedback", action: send)
				.buttonStyle(.primary)
				.unavailable(rating == 0, because: "Inactive until you choose a rating")
				.floatingBar()
		}
	}

	private var order: PlacedOrder? { tracker.order(orderID) }

	private var header: some View {
		VStack(alignment: .leading, spacing: Spacing.xSmall) {
			if let order {
				Text(subtitle(for: order))
					.font(.secondary)
					.foregroundStyle(Color.inkSecondary)
			}
			Text(Route.rate(orderID).title)
				.font(.sectionTitle)
				.foregroundStyle(Color.ink)
				.accessibilityAddTraits(.isHeader)
				.screenTitle()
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
						RatingLemon(isOn: rating >= value)
							.scaleEffect(rating == value ? 1.18 : 1)
							.frame(maxWidth: .infinity, minHeight: 56)
							.contentShape(Rectangle())
					}
					.buttonStyle(.plain)
					.accessibilityLabel(Text("\(value) out of 5 lemons"))
					.accessibilityAddTraits(rating == value ? .isSelected : [])
				}
			}
			// One element with VoiceOver, five buttons for Voice Control,
			// Switch Control and the keyboard.
			.replacedForVoiceOver { AdjustableControl.rating(rating) { rating = $0 } }

			Text(rating == 0 ? String(localized: "Tap a lemon to rate") : Self.word(for: rating))
				.font(.body17Semibold)
				.foregroundStyle(rating == 0 ? Color.inkSecondary : Color.brandText)
				.contentTransition(.opacity)
				.accessibilityHidden(true)
		}
		.padding(.vertical, Spacing.medium)
		.frame(maxWidth: .infinity)
		.voiceOverSection()
		.background(Color.surface, in: RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous))
		.overlay(RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous).strokeBorder(Color.hairline))
	}

	/// What a rating means, under the lemons and after the number in VoiceOver.
	static func word(for rating: Int) -> String {
		switch rating {
		case 1: String(localized: "Not great")
		case 2: String(localized: "Could be better")
		case 3: String(localized: "Good")
		case 4: String(localized: "Very good")
		default: String(localized: "Loved it")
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
							.multilineTextAlignment(.leading)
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
			// The field has the same name.
			SectionCaption("A word for the kitchen")
				.accessibilityHidden(true)
			// One line with VoiceOver, as for the note of an order.
			TextField("A word for the kitchen", text: $note, prompt: Text("Something missing or wrong?").foregroundStyle(Color.inkSecondary), axis: isVoiceOverOn ? .horizontal : .vertical)
				.submitLabel(isVoiceOverOn ? .done : .return)
				.focused($isNoteFocused)
				.leftWithTab($note, focus: $isNoteFocused)
				.lineLimit(2...6)
				.font(.body17)
				.foregroundStyle(Color.ink)
				.padding(.horizontal, Spacing.large + Spacing.xSmall)
				.padding(.vertical, Spacing.medium + 2)
				// With a prompt, the title isn't read at all.
				.accessibilityLabel(Text("A word for the kitchen"))
				.fieldSurface(RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous)) { isNoteFocused = true }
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
		VoiceOver.announce(String(localized: "Enjoy your meal, and thanks for your rating!"), after: .seconds(1))
		dismiss()
	}
}

extension AdjustableControl {
	/// The five lemons, as VoiceOver reads and changes them.
	static func rating(_ rating: Int, onChange: @escaping (Int) -> Void) -> AdjustableControl {
		let describe: (Int) -> String = {
			$0 == 0 ? String(localized: "Not rated") : String(localized: "\($0) out of 5 lemons") + ", " + RateView.word(for: $0)
		}
		return AdjustableControl(
			name: String(localized: "Rating"),
			number: rating,
			range: 1...5,
			start: rating == 0 ? 5 : nil,
			unit: String(localized: "Rating"),
			describe: describe,
			summary: {
				Summary(
					label: $0 == 0 ? String(localized: "Rating") : String(localized: "Selected rating"),
					value: describe($0) + ". " + String(localized: "Adjust the rating")
				)
			},
			onChange: onChange
		)
	}
}

/// A lemon of the rating: yellow once given, else pale with an outline dark
/// enough to be seen on the card.
private struct RatingLemon: View {
	let isOn: Bool

	/// The image has no outline of its own: its shape is drawn in eight
	/// directions around the card's color.
	private static let outline = (0..<8).map { step in
		let angle = Double(step) * .pi / 4
		return CGSize(width: cos(angle), height: sin(angle))
	}

	var body: some View {
		ZStack {
			if !isOn {
				ForEach(Self.outline.indices, id: \.self) { index in
					shape(Color.inkTertiary).offset(Self.outline[index])
				}
				shape(Color.surface)
			}
			Image("LemonMark")
				.resizable()
				.scaledToFit()
				.accessibilityIgnoresInvertColors()
				.saturation(isOn ? 1 : 0)
				.opacity(isOn ? 1 : 0.35)
		}
		.frame(height: 40)
	}

	private func shape(_ color: Color) -> some View {
		Image("LemonMark")
			.renderingMode(.template)
			.resizable()
			.scaledToFit()
			.foregroundStyle(color)
	}
}
