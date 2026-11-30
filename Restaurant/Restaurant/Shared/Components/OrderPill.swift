import SwiftUI

/// The dark glass bar that floats over the home indicator. On the menu it
/// shows the order's count and total next to "View order"; it replaces the
/// tab bar. The trailing view is the action, so the caller decides whether it
/// is a button or a navigation link.
struct OrderPill<Trailing: View>: View {
	let caption: Text
	let amount: String
	@ViewBuilder var trailing: Trailing

	var body: some View {
		HStack(spacing: Spacing.medium) {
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

			Spacer(minLength: Spacing.small)

			trailing
		}
		.padding(.leading, Spacing.xLarge)
		.padding(.trailing, Spacing.small)
		.padding(.vertical, Spacing.small)
		.glass(.pill)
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
