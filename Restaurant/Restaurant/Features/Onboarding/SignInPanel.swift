import AuthenticationServices
import SwiftUI

/// Sign in with Apple, or an email. Used by the first screen and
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
		VStack(alignment: .leading, spacing: Spacing.large) {
			SignInWithAppleButton(.continue) { request in
				request.requestedScopes = [.fullName, .email]
			} onCompletion: { result in
				handle(result)
			}
			.signInWithAppleButtonStyle(colorScheme == .dark ? .white : .black)
			.frame(height: 52)
			.clipShape(Capsule())
			.voiceOverSection()

			divider

			if viewModel.appleKeptEmail {
				Text("Apple didn't share your email this time. Enter it below.")
					.font(.secondary)
					.foregroundStyle(Color.inkSecondary)
					.fixedSize(horizontal: false, vertical: true)
					.voiceOverSection()
					.padding(.horizontal, Spacing.xSmall)
			}

			ContactForm(viewModel: viewModel)
				.voiceOverSection()

			Button("Continue", action: continueWithForm)
				.buttonStyle(.primary)
				.unavailable(!viewModel.canContinue, because: "Inactive until you enter a valid email")
				.voiceOverSection()
				.hiddenWhilePinned(isButtonPinned)
		}
		.tint(Color.brandText)
		// All in the title, and its button in ink: iOS's gray for a message, and
		// the page's tint on a button, can be too pale to read.
		.alert("Sign in with Apple didn't work. Enter your email instead.", isPresented: $appleFailed) {
			Button("OK", role: .cancel) {}
		}
		.tint(Color.ink)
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
			if viewModel.signInWithApple(userID: credential.user, name: credential.fullName, email: credential.email, accounts: accounts) {
				onSignedIn()
			} else {
				VoiceOver.announce(String(localized: "Apple didn't share your email this time. Enter it below."), after: .seconds(1))
			}
		case .failure(let error):
			// Closing Apple's sheet is a choice, not a failure.
			if (error as? ASAuthorizationError)?.code != .canceled {
				appleFailed = true
			}
		}
	}
}
