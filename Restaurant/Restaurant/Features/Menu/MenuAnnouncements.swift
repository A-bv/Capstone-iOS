import SwiftUI

/// What VoiceOver says about the menu when it changes away from its cursor:
/// the answer to "Try again", and the number of results of a search.
struct MenuAnnouncements: ViewModifier {
	let viewModel: MenuViewModel
	let isSearching: Bool
	/// Whether "Try again" was tapped and the answer is still to come.
	@Binding var isRetrying: Bool

	func body(content: Content) -> some View {
		content
			// "Try again" goes away once tapped, and the answer comes later.
			.onChange(of: viewModel.state) { _, state in
				switch state {
				case .loading where isRetrying:
					VoiceOver.announce(String(localized: "Loading the menu…"))
				case .loaded where isRetrying:
					isRetrying = false
					VoiceOver.announce(viewModel.isMenuEmpty ? MenuView.emptyMenuMessage : String(localized: "Menu loaded"))
				case .failed(let message) where viewModel.dishes.isEmpty:
					isRetrying = false
					VoiceOver.announce(message)
				default: break
				}
			}
			// The results change below the field, away from VoiceOver: said
			// once typing pauses, and not when the screen comes back.
			.task(id: viewModel.query) {
				guard isSearching, !viewModel.query.isEmpty else { return }
				try? await Task.sleep(for: .seconds(1))
				guard !Task.isCancelled, !viewModel.dishes.isEmpty else { return }
				let count = viewModel.filteredDishes.count
				VoiceOver.announce(count == 0
					? String(localized: "No results")
					: String(AttributedString(localized: "^[\(count) result](inflect: true)").characters))
			}
	}
}
