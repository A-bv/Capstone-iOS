import SwiftUI

/// The sauces and extras to tick.
struct DishOptions: View {
	let options: [DishExtra]
	@Binding var extras: [DishExtra]

	var body: some View {
		VStack(alignment: .leading, spacing: Spacing.small) {
			DishCaption("Sauces and extras")
			FlowLayout(spacing: Spacing.small) {
				ForEach(options) { extra in
					OptionChip(extra: extra, isSelected: extras.contains(extra)) {
						toggle(extra)
					}
				}
			}
		}
		.sensoryFeedback(.selection, trigger: extras)
	}

	private func toggle(_ extra: DishExtra) {
		if let index = extras.firstIndex(of: extra) {
			extras.remove(at: index)
		} else {
			extras.append(extra)
		}
	}
}

/// A sauce or extra, ticked on the dish's page: "Tzatziki +$1.00".
private struct OptionChip: View {
	let extra: DishExtra
	let isSelected: Bool
	let action: () -> Void

	@Environment(\.dynamicTypeSize) private var dynamicTypeSize

	var body: some View {
		// A capsule, except around the two lines of the largest text.
		let shape = RoundedRectangle(cornerRadius: dynamicTypeSize.isAccessibilitySize ? CornerRadius.tile : 100, style: .continuous)
		Button(action: action) {
			HStack(spacing: 6) {
				Image(systemName: isSelected ? "checkmark" : "plus")
					.font(.system(size: 12, weight: .bold))
				AdaptiveRow(spacing: 6) { _ in
					Text(verbatim: extra.name)
					if extra.price > 0 {
						Text(verbatim: "+" + Money.format(extra.price))
							.monospacedDigit()
							.opacity(isSelected ? 1 : 0.8)
							.fixedSize()
					}
				}
			}
			.font(.secondaryBold)
			.multilineTextAlignment(.leading)
			.foregroundStyle(isSelected ? Color.white : Color.ink)
			.padding(.horizontal, Spacing.medium)
			.padding(.vertical, 6)
			.frame(minHeight: 36)
			.background(isSelected ? Color.brand : Color.surface, in: shape)
			.overlay(shape.strokeBorder(isSelected ? Color.clear : Color.hairline, lineWidth: 1))
			// Taller to the touch than to the eye, up to the next row's.
			.padding(.vertical, 4)
			.contentShape(Rectangle())
		}
		.buttonStyle(.plain)
		.padding(.vertical, -4)
		.animation(.snappy, value: isSelected)
		.accessibilityLabel(Text(verbatim: extra.name))
		.accessibilityValue(extra.price > 0 ? Text(verbatim: "+" + Money.format(extra.price)) : Text("Free"))
		.accessibilityAddTraits(isSelected ? .isSelected : [])
	}
}
