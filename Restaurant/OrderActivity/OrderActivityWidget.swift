import ActivityKit
import SwiftUI
import WidgetKit

/// An order on its way, on the Lock Screen and in the Dynamic Island: when it
/// arrives, where it is, and a four-step progress bar.
struct OrderActivityWidget: Widget {
	/// Keeps the text and the bar clear of the island's rounded corners,
	/// which cut what reaches the edge.
	private let islandInset: CGFloat = 12

	var body: some WidgetConfiguration {
		ActivityConfiguration(for: OrderActivityAttributes.self) { context in
			LockScreenView(order: context.attributes, state: context.state)
				.activityBackgroundTint(Color(red: 0.11, green: 0.094, blue: 0.075).opacity(0.72))
				.activitySystemActionForegroundColor(.white)
		} dynamicIsland: { context in
			DynamicIsland {
				DynamicIslandExpandedRegion(.leading) {
					VStack(alignment: .leading, spacing: 2) {
						Text(verbatim: context.state.headline(isDelivery: context.attributes.isDelivery))
							.font(.dishName)
							.foregroundStyle(.white)
							.lineLimit(1)
							.minimumScaleFactor(0.8)
						Text("Little Lemon · ^[\(context.attributes.itemCount) item](inflect: true)")
							.font(.secondary)
							.foregroundStyle(.white.opacity(0.7))
							.lineLimit(1)
					}
					.padding(.leading, islandInset)
					// Beside the camera the leading region is narrow; a long
					// headline moves below it rather than wrapping.
					.dynamicIsland(verticalPlacement: .belowIfTooWide)
				}
				DynamicIslandExpandedRegion(.trailing) {
					VStack(alignment: .trailing, spacing: 2) {
						Text(context.attributes.isDelivery ? "Arriving" : "Ready")
							.font(.eyebrow)
							.textCase(.uppercase)
							.foregroundStyle(.white.opacity(0.7))
						Text(context.state.shownTime(isDelivery: context.attributes.isDelivery), format: .dateTime.hour().minute())
							.font(.dishName)
							.foregroundStyle(Color.lemon)
					}
					.padding(.trailing, islandInset)
				}
				DynamicIslandExpandedRegion(.bottom) {
					StepBar(state: context.state, isDelivery: context.attributes.isDelivery, showsLabels: false)
						.padding(.horizontal, islandInset)
						.padding(.vertical, 6)
				}
			} compactLeading: {
				Image("LemonMark")
					.resizable()
					.scaledToFit()
					.frame(height: 18)
					.accessibilityLabel(Text(verbatim: "Little Lemon, " + context.state.headline(isDelivery: context.attributes.isDelivery)))
			} compactTrailing: {
				Text(context.state.shownTime(isDelivery: context.attributes.isDelivery), format: .dateTime.hour().minute())
					.font(.system(.subheadline, design: .rounded, weight: .semibold))
					.foregroundStyle(Color.lemon)
					.monospacedDigit()
					.accessibilityLabel(context.state.spokenTime(isDelivery: context.attributes.isDelivery))
			} minimal: {
				Image("LemonMark")
					.resizable()
					.scaledToFit()
					.frame(height: 16)
					.accessibilityLabel(Text(verbatim: "Little Lemon, " + context.state.headline(isDelivery: context.attributes.isDelivery)))
			}
			.keylineTint(Color.lemon)
		}
	}
}

// MARK: - Lock Screen

private struct LockScreenView: View {
	let order: OrderActivityAttributes
	let state: OrderActivityAttributes.ContentState

	@Environment(\.dynamicTypeSize) private var dynamicTypeSize

	var body: some View {
		if dynamicTypeSize.isAccessibilitySize {
			LargeTextCard(order: order, state: state)
		} else {
			FullCard(order: order, state: state)
		}
	}
}

/// The status, the time and the progress bar alone, so the largest text sizes
/// can show them much bigger. The font sizes are fixed because iOS stops
/// enlarging the activity's text here, and they keep it under 160 points,
/// where iOS may cut it.
/// VoiceOver still gets what the full card says.
private struct LargeTextCard: View {
	let order: OrderActivityAttributes
	let state: OrderActivityAttributes.ContentState

	private var headline: String { state.headline(isDelivery: order.isDelivery) }
	private var sentence: String { state.sentence(dishes: order.dishSummary, isDelivery: order.isDelivery) }

	var body: some View {
		VStack(alignment: .leading, spacing: 0) {
			Text(verbatim: headline)
				.font(.custom("MarkaziText-SemiBold", fixedSize: 44))
				.foregroundStyle(.white)
				.accessibilityLabel(Text(verbatim: "Little Lemon, \(headline). \(sentence)"))
			if state.isCancelled {
				Text(verbatim: sentence)
					.font(.custom("Karla-Bold", fixedSize: 24))
					.foregroundStyle(.white.opacity(0.8))
					.accessibilityHidden(true)
			} else {
				HStack(alignment: .firstTextBaseline, spacing: 10) {
					Text(verbatim: state.timeLabel(isDelivery: order.isDelivery))
						.font(.custom("Karla-Bold", fixedSize: 24))
						.textCase(.uppercase)
						.foregroundStyle(.white.opacity(0.8))
					Text(state.shownTime(isDelivery: order.isDelivery), format: .dateTime.hour().minute())
						.font(.custom("MarkaziText-SemiBold", fixedSize: 48))
						.foregroundStyle(Color.lemon)
				}
				StepBar(state: state, isDelivery: order.isDelivery, showsLabels: false)
					.padding(.top, 8)
			}
		}
		.lineLimit(1)
		.minimumScaleFactor(0.7)
		.frame(maxWidth: .infinity, alignment: .leading)
		.padding(16)
	}
}

private struct FullCard: View {
	let order: OrderActivityAttributes
	let state: OrderActivityAttributes.ContentState

	@Environment(\.dynamicTypeSize) private var dynamicTypeSize
	/// iOS cuts the activity at 160 points: larger text leaves out the step
	/// names, which the headline already gives.
	private var isRoomy: Bool { dynamicTypeSize <= .large }

	var body: some View {
		VStack(alignment: .leading, spacing: isRoomy ? 8 : 6) {
			VStack(alignment: .leading, spacing: 2) {
				// The status goes next to the time, not below it: the sentence
				// then has room for its two lines.
				HStack(alignment: .lastTextBaseline) {
					VStack(alignment: .leading, spacing: 4) {
						HStack(spacing: 6) {
							Image("LemonMark")
								.resizable()
								.scaledToFit()
								.frame(height: 20)
								.accessibilityHidden(true)
							Text(verbatim: "Little Lemon")
								.font(.secondaryBold)
								.foregroundStyle(.white.opacity(0.85))
						}
						Text(verbatim: state.headline(isDelivery: order.isDelivery))
							.font(.dishName)
							.foregroundStyle(.white)
					}
					Spacer()
					if !state.isCancelled {
						VStack(alignment: .trailing, spacing: 0) {
							Text(verbatim: state.timeLabel(isDelivery: order.isDelivery))
								.font(.eyebrow)
								.textCase(.uppercase)
								.foregroundStyle(.white.opacity(0.8))
							Text(state.shownTime(isDelivery: order.isDelivery), format: .dateTime.hour().minute())
								.font(.sectionTitle)
								.foregroundStyle(Color.lemon)
						}
					}
				}
				Text(verbatim: state.sentence(dishes: order.dishSummary, isDelivery: order.isDelivery))
					.font(.secondary)
					.foregroundStyle(.white.opacity(0.8))
					.lineLimit(2)
			}

			if !state.isCancelled {
				StepBar(state: state, isDelivery: order.isDelivery, showsLabels: isRoomy)
			}
		}
		.padding(16)
		.dynamicTypeSize(...DynamicTypeSize.xxLarge)
	}
}

// MARK: - Progress

/// Four segments that fill in lemon as the order moves, with the step names
/// under them on the Lock Screen.
private struct StepBar: View {
	let state: OrderActivityAttributes.ContentState
	let isDelivery: Bool
	let showsLabels: Bool

	var body: some View {
		VStack(spacing: 6) {
			HStack(spacing: 4) {
				ForEach(0..<OrderActivityAttributes.stepCount, id: \.self) { step in
					Capsule()
						.fill(step <= state.step ? AnyShapeStyle(Color.lemon) : AnyShapeStyle(Color.white.opacity(0.2)))
						.frame(height: 6)
				}
			}
			if showsLabels {
				HStack(spacing: 4) {
					ForEach(0..<OrderActivityAttributes.stepCount, id: \.self) { step in
						Text(verbatim: OrderActivityAttributes.ContentState.shortTitle(of: step, isDelivery: isDelivery))
							.font(.eyebrow)
							.foregroundStyle(step <= state.step ? Color.white : Color.white.opacity(0.75))
							.lineLimit(1)
							.minimumScaleFactor(0.8)
							.frame(maxWidth: .infinity, alignment: .leading)
					}
				}
			}
		}
		.accessibilityElement(children: .ignore)
		.accessibilityLabel(Text("Step \(state.step + 1) of \(OrderActivityAttributes.stepCount)"))
	}
}

// MARK: - Wording

extension OrderActivityAttributes.ContentState {
	func headline(isDelivery: Bool) -> String {
		if isCancelled { return String(localized: "Order cancelled") }
		switch step {
		case 0: return String(localized: "Order confirmed")
		case 1: return String(localized: "In the kitchen")
		case 2: return isDelivery ? String(localized: "On the way") : String(localized: "Ready to collect")
		default: return isDelivery ? String(localized: "Delivered") : String(localized: "Picked up")
		}
	}

	func sentence(dishes: String, isDelivery: Bool) -> String {
		let time = stepDate.formatted(.dateTime.hour().minute())
		if isCancelled { return String(localized: "Nothing was charged.") }
		switch step {
		case 0: return String(localized: "The kitchen has your order.")
		case 1: return String(localized: "The kitchen is preparing \(dishes).")
		case 2: return isDelivery ? String(localized: "\(dishes) left the kitchen at \(time).") : String(localized: "Waiting for you at the counter since \(time).")
		default: return String(localized: "Enjoy your meal!")
		}
	}

	/// What the time next to it stands for.
	func timeLabel(isDelivery: Bool) -> String {
		if step == 3 { return headline(isDelivery: isDelivery) }
		return isDelivery ? String(localized: "Arriving") : String(localized: "Ready")
	}

	/// When the step was reached once the order is there or at the counter,
	/// else the estimate.
	func shownTime(isDelivery: Bool) -> Date {
		step == 3 || (step == 2 && !isDelivery) ? stepDate : estimatedArrival
	}

	/// The time alone in the Dynamic Island, in words for VoiceOver.
	func spokenTime(isDelivery: Bool) -> Text {
		let time = estimatedArrival.formatted(.dateTime.hour().minute())
		if isDelivery { return Text("Arriving around \(time)") }
		if step == 2 { return Text(verbatim: sentence(dishes: "", isDelivery: false)) }
		return Text("Ready to collect around \(time)")
	}

	static func shortTitle(of step: Int, isDelivery: Bool) -> String {
		switch step {
		case 0: String(localized: "Confirmed")
		case 1: String(localized: "Kitchen")
		case 2: isDelivery ? String(localized: "On the way") : String(localized: "Ready")
		default: isDelivery ? String(localized: "Delivered") : String(localized: "Picked up")
		}
	}
}

// MARK: - Previews

#Preview("Lock Screen", as: .content, using: OrderActivityAttributes.preview) {
	OrderActivityWidget()
} contentStates: {
	OrderActivityAttributes.ContentState.onTheWay
}

#Preview("Island", as: .dynamicIsland(.expanded), using: OrderActivityAttributes.preview) {
	OrderActivityWidget()
} contentStates: {
	OrderActivityAttributes.ContentState.onTheWay
}

private extension OrderActivityAttributes {
	static let preview = OrderActivityAttributes(orderID: "preview", dishSummary: "Bruschetta and Pasta", itemCount: 2, isDelivery: true)
}

private extension OrderActivityAttributes.ContentState {
	static let onTheWay = OrderActivityAttributes.ContentState(step: 2, stepDate: .now, estimatedArrival: .now.addingTimeInterval(13 * 60), isCancelled: false)
}
