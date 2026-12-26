import PassKit
import SwiftUI

/// The total and the button that takes the order further: sign in, add an
/// address or pay, whichever comes next.
struct CartPayBar: View {
	let checkout: CheckoutViewModel
	let onSignIn: () -> Void
	let onAddAddress: () -> Void
	let onPay: () -> Void

	@Environment(OrderStore.self) private var order
	@Environment(\.dynamicTypeSize) private var dynamicTypeSize

	var body: some View {
		OrderPill(caption: Text("Total"), amount: Money.format(order.pricing.total), actionWidth: 220) {
			Group {
				if checkout.isPaying {
					ProgressView()
						.tint(Color.lemonInk)
						.frame(maxWidth: .infinity, minHeight: 52)
						.background(Color.lemon, in: Capsule())
						.accessibilityLabel(Text("Paying"))
				} else if checkout.blocker == .needsAccount {
					Button("Sign in", action: takeNextStep)
						.buttonStyle(.primary)
						// What it's for comes first; Voice Control keeps the title.
						.accessibilityLabel(Text("Order, sign in"))
						.accessibilityInputLabels([Text("Sign in")])
				} else if checkout.blocker == .needsAddress {
					Button("Add an address", action: takeNextStep)
						.buttonStyle(.primary)
						.accessibilityLabel(Text("Order, add an address"))
						.accessibilityInputLabels([Text("Add an address")])
				} else if checkout.paymentMethod == .applePay {
					PayWithApplePayButton(.plain, action: takeNextStep)
						.payWithApplePayButtonStyle(.white)
						.frame(height: dynamicTypeSize.putsBarsInPage ? 80 : 52)
						.clipShape(Capsule())
						// PassKit's button is a UIKit view: faded in when
						// pickup replaces "Add an address", it stayed invisible.
						.transition(.identity)
				} else {
					Button("Pay \(Money.format(order.pricing.total))", action: takeNextStep)
						.buttonStyle(.primary)
						.accessibilityInputLabels([Text("Pay"), Text("Pay \(Money.format(order.pricing.total))")])
				}
			}
		}
		.sensoryFeedback(.success, trigger: checkout.isPaying) { wasPaying, isPaying in
			wasPaying && !isPaying && checkout.failureMessage == nil
		}
		.sensoryFeedback(.error, trigger: checkout.failureMessage) { _, message in message != nil }
	}

	private func takeNextStep() {
		checkout.takeNextStep(signIn: onSignIn, addAddress: onAddAddress, pay: onPay)
	}
}
