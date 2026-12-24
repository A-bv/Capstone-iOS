import SwiftUI

/// How the customer pays by default. The choice is the one the cart starts
/// with, and can still be changed there.
struct PaymentMethodsView: View {
	@Environment(ApplePayAvailability.self) private var applePay
	@State private var isTitleInBar = false

	var body: some View {
		ScrollView {
			VStack(alignment: .leading, spacing: Spacing.xLarge) {
				ScreenHeader(title: Route.paymentMethods.title, subtitle: applePay.paymentMethods.count == 1 ? "Used at checkout." : "The one chosen is used at checkout.", isSection: false, isScrolledAway: $isTitleInBar)

				PaymentMethodList()

				Text("Payment is simulated in this demo: no money moves. A real app would save cards through a payment provider, such as Stripe, rather than on the iPhone.")
					.font(.secondary)
					.foregroundStyle(Color.inkSecondary)
					.fixedSize(horizontal: false, vertical: true)
					.padding(.horizontal, Spacing.xSmall)
			}
			// One subject, one section: nothing here has a title of its own.
			.voiceOverSection()
			.padding(.horizontal, Spacing.large)
			.padding(.bottom, Spacing.xxLarge)
		}
		.background(GoldenHourBackground())
		.barTitle(Route.paymentMethods.title, isShown: isTitleInBar)
	}
}
