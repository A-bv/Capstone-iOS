import SwiftUI

/// Why there is no menu to show, with a way to ask for it again.
struct MenuUnavailable: View {
	let message: String
	let systemImage: String
	let retry: () -> Void

	var body: some View {
		ContentUnavailableView {
			Label("Menu unavailable", systemImage: systemImage)
				.foregroundStyle(Color.ink)
		} description: {
			// The system's secondary grey measures 2.5:1 on the warm ground.
			Text(message)
				.font(.body17)
				.foregroundStyle(Color.inkSecondary)
		} actions: {
			Button("Try again", action: retry)
				.buttonStyle(.primary)
		}
	}
}
