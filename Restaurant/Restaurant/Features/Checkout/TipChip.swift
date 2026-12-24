import SwiftUI

/// A tip choice with what it adds, like "15% / $3.00".
struct TipChip: View {
	let choice: TipChoice
	let amount: Decimal
	let isSelected: Bool
	let action: () -> Void

	var body: some View {
		Button(action: action) {
			VStack(spacing: 2) {
				Text(title)
					.font(.body17Bold)
				// Left out for "None" rather than faded out: invisible text
				// still counts, and fails the contrast audit.
				if choice != .none {
					Text(Money.format(amount))
						.font(.secondary)
						.monospacedDigit()
				}
			}
			.lineLimit(1)
			.minimumScaleFactor(0.7)
			.padding(.horizontal, Spacing.xSmall)
			.foregroundStyle(isSelected ? Color.white : Color.ink)
			.frame(maxWidth: .infinity, minHeight: 60)
			.background(isSelected ? Color.brand : Color.surface, in: RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous))
			.overlay(RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous).strokeBorder(isSelected ? Color.clear : Color.hairline))
		}
		.buttonStyle(.plain)
		.accessibilityLabel(choice == .none ? Text("None, no tip") : Text("\(title), \(Money.format(amount)), tip"))
		// Voice Control also takes the name on the button.
		.accessibilityInputLabels([Text(verbatim: title), choice == .none ? Text("None, no tip") : Text("\(title), \(Money.format(amount)), tip")])
		.accessibilityAddTraits(isSelected ? .isSelected : [])
	}

	private var title: String {
		switch choice {
		case .none: String(localized: "None")
		default: (choice.rate as NSDecimalNumber).doubleValue.formatted(.percent)
		}
	}
}
