import SwiftUI

/// Minus, count, plus. Olive means "in your order": the stepper replaces a
/// dish's + button once the dish is added. VoiceOver reads it as one
/// element ("Bruschetta, 2, $20.00"), changed in two steps (see
/// `AdjustableControl`); Voice Control, Switch Control and the keyboard get
/// the two buttons.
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
	/// The price of one, so VoiceOver reads the total with the quantity.
	let unitPrice: Decimal
	var minimum: Int = 0
	var look: Look = .onPhoto
	let onDecrement: () -> Void
	let onIncrement: () -> Void

	var body: some View {
		HStack(spacing: 0) {
			stepButton("minus", action: onDecrement)
				.accessibilityLabel(Text("Remove one \(name)"))
				.accessibilityInputLabels([Text("Minus"), Text("Remove one \(name)")])
				.disabled(quantity <= minimum)
				.opacity(quantity <= minimum ? 0.4 : 1)

			Text(quantity, format: .number)
				.font(.body17Bold)
				.monospacedDigit()
				.foregroundStyle(foreground)
				.frame(minWidth: 18)
				.contentTransition(.numericText(value: Double(quantity)))

			stepButton("plus", action: onIncrement)
				.accessibilityLabel(Text("Add one \(name)"))
				.accessibilityInputLabels([Text("Plus"), Text("Add one \(name)")])
		}
		.padding(.horizontal, 2)
		.background(background, in: Capsule())
		.animation(.snappy, value: quantity)
		.replacedForVoiceOver {
			AdjustableControl.quantity(of: name, quantity, unitPrice: unitPrice, minimum: minimum) { newQuantity in
				newQuantity > quantity ? onIncrement() : onDecrement()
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
		QuantityStepper(name: "Bruschetta", quantity: 1, unitPrice: 10, onDecrement: {}, onIncrement: {})
		QuantityStepper(name: "Pasta", quantity: 2, unitPrice: 12, look: .inline, onDecrement: {}, onIncrement: {})
	}
	.padding()
}
