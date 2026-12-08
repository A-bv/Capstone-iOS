import AuthenticationServices
import SwiftUI

/// Sign in with Apple, or a name and an email. Used by the first screen and
/// by the sheet that asks a guest to sign in before paying. The account
/// stays on this iPhone: there is no server to check Apple's answer with.
struct SignInPanel: View {
	@Bindable var viewModel: OnboardingViewModel
	/// Hides the form's own button while its copy is pinned above the keyboard.
	var isButtonPinned = false
	let onSignedIn: () -> Void

	@Environment(AccountStore.self) private var accounts
	@Environment(\.colorScheme) private var colorScheme
	@State private var appleFailed = false

	var body: some View {
		VStack(alignment: .leading, spacing: Spacing.xLarge) {
			SignInWithAppleButton(.continue) { request in
				request.requestedScopes = [.fullName, .email]
			} onCompletion: { result in
				handle(result)
			}
			.signInWithAppleButtonStyle(colorScheme == .dark ? .white : .black)
			.frame(height: 52)
			.clipShape(Capsule())

			divider

			if viewModel.appleKeptDetails {
				Text("Apple didn't share your name or email this time. Add what's missing below.")
					.font(.secondary)
					.foregroundStyle(Color.inkSecondary)
					.fixedSize(horizontal: false, vertical: true)
					.padding(.horizontal, Spacing.xSmall)
			}

			ContactForm(viewModel: viewModel)

			Button("Continue", action: continueWithForm)
				.buttonStyle(.primary)
				.disabled(!viewModel.canContinue)
				.hiddenWhilePinned(isButtonPinned)
		}
		.alert("Sign in with Apple didn't work", isPresented: $appleFailed) {
			Button("OK", role: .cancel) {}
		} message: {
			Text("Enter your name and email instead.")
		}
	}

	private var divider: some View {
		HStack(spacing: Spacing.medium) {
			Rectangle().fill(Color.hairline).frame(height: 1)
			Text("or")
				.font(.secondary)
				.foregroundStyle(Color.inkSecondary)
			Rectangle().fill(Color.hairline).frame(height: 1)
		}
		.accessibilityHidden(true)
	}

	private func continueWithForm() {
		guard viewModel.canContinue else { return }
		viewModel.signUp(with: accounts)
		onSignedIn()
	}

	private func handle(_ result: Result<ASAuthorization, Error>) {
		switch result {
		case .success(let authorization):
			guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else { return }
			if viewModel.signInWithApple(name: credential.fullName, email: credential.email, accounts: accounts) {
				onSignedIn()
			}
		case .failure(let error):
			// Closing Apple's sheet is a choice, not a failure.
			if (error as? ASAuthorizationError)?.code != .canceled {
				appleFailed = true
			}
		}
	}
}
