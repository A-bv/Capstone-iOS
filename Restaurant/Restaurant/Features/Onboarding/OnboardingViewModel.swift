import Foundation
import Observation

/// The sign-in form: a name and an email, typed or given by Sign in with
/// Apple. Errors only show once the person has left a field, not while
/// they type.
@MainActor
@Observable
final class OnboardingViewModel {
	var name = ""
	var email = ""
	var hasLeftName = false
	var hasLeftEmail = false
	/// Set when Apple signed the person in but kept back their name or email,
	/// which then has to be typed.
	private(set) var appleKeptDetails = false

	var isNameValid: Bool { ContactValidator.isValidName(name) }
	var isEmailValid: Bool { ContactValidator.isValidEmail(email) }
	var canContinue: Bool { isNameValid && isEmailValid }

	var showsNameError: Bool { hasLeftName && !isNameValid }
	var showsEmailError: Bool { hasLeftEmail && !email.isEmpty && !isEmailValid }

	func signUp(with accounts: AccountStore) {
		guard canContinue else { return }
		accounts.signUp(name: name, email: email)
	}

	/// Signs in with what Apple shared. Apple sends the name and the email
	/// only the first time someone uses it with the app; when either is
	/// missing, it fills in what came and leaves the rest to type. Returns
	/// whether the person is now signed in.
	@discardableResult
	func signInWithApple(name appleName: PersonNameComponents?, email appleEmail: String?, accounts: AccountStore) -> Bool {
		let formatted = appleName.map { PersonNameComponentsFormatter.localizedString(from: $0, style: .default) } ?? ""
		if !formatted.isEmpty { name = formatted }
		if let appleEmail, !appleEmail.isEmpty { email = appleEmail }
		guard canContinue else {
			appleKeptDetails = true
			return false
		}
		accounts.signUp(name: name, email: email)
		return true
	}
}
