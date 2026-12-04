import SwiftUI

/// Asked when a guest pays: the same two fields as sign-up, so the courier
/// can call and the order keeps a contact. Continuing creates the account.
struct GuestContactSheet: View {
	let onContinue: () -> Void

	@Environment(AccountStore.self) private var accounts
	@Environment(\.dismiss) private var dismiss
	@State private var viewModel = OnboardingViewModel()
	@State private var isKeyboardUp = false

	var body: some View {
		NavigationStack {
			ScrollViewReader { proxy in
				ScrollView {
					VStack(alignment: .leading, spacing: Spacing.xLarge) {
						VStack(alignment: .leading, spacing: Spacing.xSmall) {
							Text("How can we reach you?")
								.font(.sectionTitle)
								.foregroundStyle(Color.ink)
								.accessibilityAddTraits(.isHeader)
							Text("Only used for your orders, and kept on this iPhone.")
								.font(.body17)
								.foregroundStyle(Color.inkSecondary)
								.fixedSize(horizontal: false, vertical: true)
						}
						ContactForm(viewModel: viewModel)
						Button("Continue to payment", action: submit)
							.buttonStyle(.primary)
							.disabled(!viewModel.canContinue)
							.hiddenWhilePinned(isKeyboardUp)
					}
					.padding(Spacing.xLarge)
				}
				.scrollDismissesKeyboard(.interactively)
				.keyboardAction("Continue to payment", isShown: $isKeyboardUp, isEnabled: viewModel.canContinue, scroll: proxy, action: submit)
			}
			.background(Color.groundTop)
			.toolbar {
				ToolbarItem(placement: .cancellationAction) {
					Button("Cancel") { dismiss() }
				}
			}
		}
		.presentationDetents([.large])
	}

	private func submit() {
		guard viewModel.canContinue else { return }
		viewModel.signUp(with: accounts)
		dismiss()
		onContinue()
	}
}
