import SwiftUI

/// The order, one tap away from the top of the menu and of a dish: a bag on
/// the same olive circle as the avatar, with the number of items on a lemon
/// badge once there's something in it.
struct BasketButton: View {
	@Environment(OrderStore.self) private var order

	var body: some View {
		NavigationLink(value: Route.cart) {
			Image(systemName: order.isEmpty ? "bag" : "bag.fill")
				.font(.system(size: 18, weight: .semibold))
				.foregroundStyle(Color.lemon)
				.frame(width: 44, height: 44)
				.background(LinearGradient(colors: [.brand, .brandDeep], startPoint: .top, endPoint: .bottom), in: Circle())
				.toolbarCircle()
				.overlay(alignment: .topTrailing) {
					if order.itemCount > 0 {
						Text(order.itemCount, format: .number)
							.font(.system(size: 11, weight: .bold, design: .rounded))
							.monospacedDigit()
							.foregroundStyle(Color.lemonInk)
							.padding(.horizontal, 5)
							.frame(minWidth: 18, minHeight: 18)
							.background(Color.lemon, in: Capsule())
							.overlay(Capsule().strokeBorder(Color.brandDeep, lineWidth: 1.5))
							.offset(x: 4, y: -4)
							.contentTransition(.numericText(value: Double(order.itemCount)))
							.transition(.scale.combined(with: .opacity))
					}
				}
				.animation(.snappy, value: order.itemCount)
		}
		.accessibilityLabel(Text("Your order"))
		.accessibilityValue(order.isEmpty ? Text("Empty") : Text("^[\(order.itemCount) item](inflect: true)"))
	}
}
