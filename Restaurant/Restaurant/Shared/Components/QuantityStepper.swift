import SwiftUI

/// Minus, count, plus. Olive means "in your order": the stepper replaces a
/// dish's + button once the dish is added. VoiceOver reads it as one
/// adjustable element ("Bruschetta, 2"), swiped up or down to change.
struct QuantityStepper: View {
	enum Look {
		/// Olive capsule over a dish photo.
		case onPhoto
		/// Light olive capsule in a list.
		case inline
		/// Inside the dark action bar.
		case onPill
	}

	let name: String
	let quantity: Int
	var minimum: Int = 0
	var look: Look = .onPhoto
	let onDecrement: () -> Void
	let onIncrement: () -> Void

	var body: some View {
		HStack(spacing: 0) {
			stepButton("minus", action: onDecrement)
				.disabled(quantity <= minimum)
				.opacity(quantity <= minimum ? 0.4 : 1)

			Text(quantity, format: .number)
				.font(.body17Bold)
				.monospacedDigit()
				.foregroundStyle(foreground)
				.frame(minWidth: 18)
				.contentTransition(.numericText(value: Double(quantity)))

			stepButton("plus", action: onIncrement)
		}
		.padding(.horizontal, 2)
		.background(background, in: Capsule())
		.animation(.snappy, value: quantity)
		.accessibilityElement(children: .ignore)
		.accessibilityLabel(name)
		.accessibilityValue(Text(quantity, format: .number))
		.accessibilityAdjustableAction { direction in
			switch direction {
			case .increment: onIncrement()
			case .decrement: if quantity > minimum { onDecrement() }
			@unknown default: break
			}
		}
	}

	private func stepButton(_ symbol: String, action: @escaping () -> Void) -> some View {
		Button(action: action) {
			Image(systemName: symbol)
				.font(.system(size: 15, weight: .bold))
				.foregroundStyle(foreground)
				.frame(width: Metrics.minimumTapTarget, height: Metrics.minimumTapTarget)
				.contentShape(Rectangle())
		}
		.buttonStyle(.plain)
	}

	private var foreground: Color {
		look == .inline ? .brandText : .white
	}

	private var background: Color {
		switch look {
		case .onPhoto: .brand
		case .inline: .brand.opacity(0.12)
		case .onPill: .white.opacity(0.12)
		}
	}
}

#Preview {
	VStack(spacing: 20) {
		QuantityStepper(name: "Bruschetta", quantity: 1, onDecrement: {}, onIncrement: {})
		QuantityStepper(name: "Pasta", quantity: 2, look: .inline, onDecrement: {}, onIncrement: {})
	}
	.padding()
}
