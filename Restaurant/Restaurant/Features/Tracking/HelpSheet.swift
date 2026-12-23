import SwiftUI

/// Help with one order: call the restaurant, or cancel while the kitchen
/// hasn't started.
struct HelpSheet: View {
	let order: PlacedOrder

	@Environment(OrderTracker.self) private var tracker
	@Environment(\.dismiss) private var dismiss
	@State private var isConfirmingCancel = false

	/// A number in the 555-01xx range, kept for fiction, as this demo has no
	/// real restaurant behind it.
	private let phone = URL(string: "tel:+13125550100")!

	var body: some View {
		NavigationStack {
			ScrollView {
				VStack(alignment: .leading, spacing: Spacing.xLarge) {
					Text("Get help")
						.font(.sectionTitle)
						.foregroundStyle(Color.ink)
						.accessibilityAddTraits(.isHeader)

					GroupCard {
						Link(destination: phone) {
							RowLabel(title: "Call Little Lemon", subtitle: "(312) 555-0100 · a demo number", systemImage: "phone.fill", showsChevron: false)
						}
						.buttonStyle(.plain)
						if tracker.canCancel(order.id) {
							RowDivider()
							Button { isConfirmingCancel = true } label: {
								RowLabel(title: "Cancel this order", subtitle: "Possible until the kitchen starts", systemImage: "xmark", tint: .destructive, showsChevron: false)
							}
							.buttonStyle(.plain)
						}
					}

					if !tracker.canCancel(order.id), !order.isFinished {
						Text("The kitchen has started on your order, so it can no longer be cancelled.")
							.font(.secondary)
							.foregroundStyle(Color.inkSecondary)
							.fixedSize(horizontal: false, vertical: true)
					}
				}
				.padding(Spacing.xLarge)
			}
			.background(Color.groundTop)
			.toolbar {
				ToolbarItem(placement: .confirmationAction) {
					Button("Done") { dismiss() }
				}
			}
			.confirmationDialog("Cancel this order?", isPresented: $isConfirmingCancel, titleVisibility: .visible) {
				Button("Cancel order", role: .destructive) {
					tracker.cancel(order.id)
					dismiss()
				}
				Button("Keep order", role: .cancel) {}
			} message: {
				Text("The kitchen hasn't started yet. You won't be charged.")
			}
		}
		.presentationDetents([.medium, .large])
		// No rush to decide: the kitchen waits while the sheet is open.
		.onAppear { tracker.hold(order.id) }
		.onDisappear { tracker.resume(order.id) }
	}
}
