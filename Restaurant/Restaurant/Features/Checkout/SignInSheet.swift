import SwiftUI

/// Asked when a guest pays: Sign in with Apple, or an email.
/// Signing in creates the account on this iPhone and goes on to payment.
struct SignInSheet: View {
	let onSignedIn: () -> Void

	@Environment(AccountStore.self) private var accounts
	@Environment(\.dismiss) private var dismiss
	@State private var viewModel = OnboardingViewModel()
	@State private var isKeyboardUp = false
	@State private var contentHeight: CGFloat = 0

	var body: some View {
		NavigationStack {
			ScrollViewReader { proxy in
				ScrollView {
					VStack(alignment: .leading, spacing: Spacing.xLarge) {
						VStack(alignment: .leading, spacing: Spacing.xSmall) {
							Text("Sign in to order")
								.font(.sectionTitle)
								.foregroundStyle(Color.ink)
								.accessibilityAddTraits(.isHeader)
								.screenTitle()
							Text("Your account and your orders stay on this iPhone.")
								.font(.body17)
								.foregroundStyle(Color.inkSecondary)
								.fixedSize(horizontal: false, vertical: true)
						}
						.voiceOverSection()
						SignInPanel(viewModel: viewModel, isButtonPinned: isKeyboardUp, onSignedIn: finish)
					}
					.padding(Spacing.xLarge)
					.measuredHeight($contentHeight)
				}
				.scrollDismissesKeyboard(.interactively)
				.keyboardAction("Continue", isShown: $isKeyboardUp, isEnabled: viewModel.canContinue, because: "Inactive until you enter a valid email", scroll: proxy) {
					viewModel.signUp(with: accounts)
					finish()
				}
			}
			.background(Color.groundTop)
			.toolbar {
				ToolbarItem(placement: .cancellationAction) {
					Button("Cancel") { dismiss() }
				}
			}
		}
		.fittedSheet(to: contentHeight)
	}

	private func finish() {
		guard accounts.isSignedIn else { return }
		dismiss()
		VoiceOver.announce(String(localized: "You're signed in"), after: .seconds(1))
		onSignedIn()
	}
}
