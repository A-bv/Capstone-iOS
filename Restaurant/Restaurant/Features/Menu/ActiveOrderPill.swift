import SwiftUI

/// The order on its way, with the way to follow it.
struct ActiveOrderPill: View {
	let order: PlacedOrder

	var body: some View {
		OrderPill(
			caption: Text(verbatim: order.status.title(for: order.fulfillment)),
			amount: order.readySince?.formatted(.dateTime.hour().minute()) ?? String(localized: "Around \(order.estimatedArrival.formatted(.dateTime.hour().minute()))"),
			actionWidth: 140
		) {
			NavigationLink(value: Route.tracking(order.id)) {
				Text("Track")
			}
			.buttonStyle(.primary)
			.accessibilityLabel(Text("Track your order"))
			.accessibilityInputLabels([Text("Track"), Text("Track your order")])
		}
	}
}
