import SwiftUI

/// Help with one order: call the restaurant, or cancel while the kitchen
/// hasn't started.
struct HelpSheet: View {
	let order: PlacedOrder

	@Environment(TrackingStore.self) private var tracker
	@Environment(\.dismiss) private var dismiss
	@State private var isConfirmingCancel = false

	/// A number in the 555-01xx range, kept for fiction, as this demo has no
	/// real restaurant behind it.
	private let phone = URL(string: "tel:+13125550100")!

	var body: some View {
		NavigationStack {
			ScrollView {
				VStack(alignment: .leading, spacing: Spacing.xLarge) {
					title
					actions
					tooLateNote
				}
				// One subject, one section: nothing here has a title of its own.
				.voiceOverSection()
				.padding(Spacing.xLarge)
			}
			.background(Color.groundTop)
			.toolbar {
				ToolbarItem(placement: .confirmationAction) {
					Button("Done") { dismiss() }
				}
			}
			.tint(Color.brandText)
			// Its button in ink, not in iOS's destructive red, too pale to read, nor
			// in the page's tint. All in the title: over the dark card behind, iOS's
			// gray for a message is too pale too.
			.confirmationDialog("Cancel this order? The kitchen hasn't started yet. You won't be charged.", isPresented: $isConfirmingCancel, titleVisibility: .visible) {
				Button("Cancel order", action: cancel)
				Button("Keep order", role: .cancel) {}
			}
			.tint(Color.ink)
		}
		.presentationDetents([.medium, .large])
		// No rush to decide: the kitchen waits while the sheet is open.
		.onAppear { tracker.hold(order.id) }
		.onDisappear { tracker.resume(order.id) }
	}

	private var title: some View {
		Text("Get help")
			.font(.sectionTitle)
			.foregroundStyle(Color.ink)
			.accessibilityAddTraits(.isHeader)
			.screenTitle()
	}

	private var actions: some View {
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
	}

	/// Once the kitchen has started, why there is no button to cancel.
	@ViewBuilder
	private var tooLateNote: some View {
		if !tracker.canCancel(order.id), !order.isFinished {
			Text("The kitchen has started on your order, so it can no longer be cancelled.")
				.font(.secondary)
				.foregroundStyle(Color.inkSecondary)
				.fixedSize(horizontal: false, vertical: true)
		}
	}

	private func cancel() {
		guard tracker.canCancel(order.id) else {
			// The sheet stays, and says the same.
			VoiceOver.announce(String(localized: "The kitchen has started on your order, so it can no longer be cancelled."))
			return
		}
		tracker.cancel(order.id)
		dismiss()
	}
}
