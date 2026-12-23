import SwiftUI

/// The dark glass bar that floats over the home indicator. On the menu it
/// shows the order's count and total next to "View order"; it replaces the
/// tab bar. The trailing view is the action, so the caller decides whether it
/// is a button or a navigation link.
struct OrderPill<Trailing: View>: View {
	let caption: Text
	let amount: String
	/// How wide the action may grow beside the total.
	var actionWidth: CGFloat = 200
	@ViewBuilder var trailing: Trailing

	@Environment(\.dynamicTypeSize) private var dynamicTypeSize
	@Environment(\.verticalSizeClass) private var verticalSizeClass

	var body: some View {
		// Side by side, or the total above a full-width action at
		// accessibility text sizes, so the action's title stays whole. An
		// iPhone on its side has the width for both, and no height to spare.
		let isStacked = dynamicTypeSize.putsBarsInPage || (dynamicTypeSize.isAccessibilitySize && verticalSizeClass != .compact)
		let layout = isStacked
			? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.small))
			: AnyLayout(HStackLayout(spacing: Spacing.medium))

		layout {
			VStack(alignment: .leading, spacing: 2) {
				caption
					.font(.eyebrow)
					.tracking(1.2)
					.textCase(.uppercase)
					.foregroundStyle(Color.white.opacity(0.78))
				Text(amount)
					.font(.dishName)
					.monospacedDigit()
					.foregroundStyle(Color.white)
					.contentTransition(.numericText())
			}
			.accessibilityElement(children: .combine)
			// The total and the action are a section each, so VoiceOver's
			// Containers rotor stops on both: it skips a section in another.
			.floatingBar()

			if !isStacked {
				Spacer(minLength: Spacing.small)
			}

			trailing
				.frame(maxWidth: isStacked ? .infinity : actionWidth)
				.floatingBar()
		}
		.padding(.leading, isStacked ? Spacing.large : Spacing.xLarge)
		.padding(.trailing, isStacked ? Spacing.large : Spacing.small)
		.padding(.vertical, isStacked ? Spacing.large : Spacing.small)
		// A capsule only while it's one line: stacked, its round ends
		// would cut into the text.
		.glass(.pill, in: isStacked
			? AnyShape(RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous))
			: AnyShape(Capsule()))
		.cardShadow()
		.padding(.horizontal, Spacing.large)
		.padding(.bottom, Spacing.small)
	}
}

#Preview {
	OrderPill(caption: Text(verbatim: "2 items"), amount: "$20.00") {
		Button("View order") {}
			.buttonStyle(.primary)
	}
	.frame(maxHeight: .infinity, alignment: .bottom)
	.background(GoldenHourBackground())
}
