import SwiftUI

/// No dish matches the search. The system's own search view, in the app's
/// ink: its grey is too faint on the warm ground.
struct MenuNoResults: View {
	let query: String

	var body: some View {
		ContentUnavailableView {
			Label("No results for “\(query)”", systemImage: "magnifyingglass")
				.foregroundStyle(Color.ink)
		} description: {
			Text("Check the spelling or try another dish.")
				.font(.body17)
				.foregroundStyle(Color.inkSecondary)
		}
	}
}
