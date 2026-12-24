import LocalAuthentication
import SwiftUI

extension PaymentMethod {
	var title: String {
		switch self {
		case .applePay: String(localized: "Apple Pay")
		// The demo card: Stripe's test number, so nobody mistakes it for a real one.
		case .card: String(localized: "Visa •••• 4242")
		}
	}

	/// The title as said to Voice Control: "Tap Visa".
	var shortTitle: String {
		switch self {
		case .applePay: title
		case .card: "Visa"
		}
	}

	/// The title as VoiceOver says it, rather than four times "bullet".
	var spokenTitle: String {
		switch self {
		case .applePay: title
		case .card: String(localized: "Visa ending in 4242")
		}
	}

	var subtitle: String {
		switch self {
		case .applePay: Self.hasTouchID ? String(localized: "Pay with Touch ID") : String(localized: "Pay with Face ID")
		case .card: String(localized: "Demo card · expires 08/28")
		}
	}

	/// Whether this iPhone confirms with a finger rather than a face.
	private static let hasTouchID: Bool = {
		let context = LAContext()
		_ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
		return context.biometryType == .touchID
	}()

	var systemImage: String {
		switch self {
		case .applePay: "apple.logo"
		case .card: "creditcard.fill"
		}
	}

	var tint: Color {
		switch self {
		case .applePay: .black
		case .card: .brand
		}
	}
}

/// A payment method with a radio mark, for the cart and the profile. The
/// mark is left out when the method is the only one: a radio mark with
/// nothing to choose between reads as a choice that isn't one.
struct PaymentMethodRow: View {
	let method: PaymentMethod
	let isSelected: Bool
	var isOnlyChoice = false

	var body: some View {
		HStack(spacing: Spacing.medium) {
			IconTile(systemName: method.systemImage, tint: method.tint)
			VStack(alignment: .leading, spacing: 2) {
				Text(verbatim: method.title)
					.font(.body17Semibold)
					.foregroundStyle(Color.ink)
					.accessibilityLabel(Text(verbatim: method.spokenTitle))
				Text(verbatim: method.subtitle)
					.font(.secondary)
					.foregroundStyle(Color.inkSecondary)
			}
			.frame(maxWidth: .infinity, alignment: .leading)
			if !isOnlyChoice {
				RadioMark(isOn: isSelected)
			}
		}
		.padding(Spacing.medium)
		.contentShape(Rectangle())
		.accessibilityElement(children: .combine)
		.accessibilityInputLabels([Text(verbatim: method.shortTitle), Text(verbatim: method.title)])
		.accessibilityAddTraits(isOnlyChoice ? [] : isSelected ? [.isSelected, .isButton] : .isButton)
	}
}

/// The ways to pay on this iPhone, one of them chosen, for the cart and the
/// profile.
struct PaymentMethodList: View {
	@Environment(OrderStore.self) private var order
	@Environment(ApplePayAvailability.self) private var applePay

	var body: some View {
		let methods = applePay.paymentMethods
		GroupCard {
			ForEach(Array(methods.enumerated()), id: \.element) { index, method in
				if index > 0 { RowDivider() }
				if methods.count == 1 {
					PaymentMethodRow(method: method, isSelected: true, isOnlyChoice: true)
				} else {
					Button { order.paymentMethod = method } label: {
						PaymentMethodRow(method: method, isSelected: order.paymentMethod == method)
					}
					.buttonStyle(.plain)
				}
			}
		}
		.sensoryFeedback(.selection, trigger: order.paymentMethod)
	}
}

/// The round mark of a choice in a list: a ring, filled when chosen.
struct RadioMark: View {
	let isOn: Bool

	var body: some View {
		ZStack {
			Circle()
				.strokeBorder(isOn ? Color.brandText : Color.inkTertiary, lineWidth: 2)
			Circle()
				.fill(Color.brandText)
				.padding(5)
				.scaleEffect(isOn ? 1 : 0.2)
				.opacity(isOn ? 1 : 0)
		}
		.frame(width: 24, height: 24)
		.animation(.snappy, value: isOn)
		.accessibilityHidden(true)
	}
}
