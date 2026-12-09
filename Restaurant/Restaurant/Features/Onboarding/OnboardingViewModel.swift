import Foundation
import Observation

/// The sign-in form: an email, typed or given by Sign in with Apple, with
/// the name Apple shares, if any. The name can be added later in the
/// profile. The error only shows once the person has left the field, not
/// while they type.
@MainActor
@Observable
final class OnboardingViewModel {
	var email = ""
	var hasLeftEmail = false
	/// Set when Apple signed the person in but kept back their email, which
	/// then has to be typed.
	private(set) var appleKeptEmail = false
	/// The name Apple shared, kept for when the email is typed.
	private var appleName = ""
	/// The Apple ID's user identifier, kept with the account.
	private var appleUserID: String?

	var isEmailValid: Bool { ContactValidator.isValidEmail(email) }
	var canContinue: Bool { isEmailValid }

	var showsEmailError: Bool { hasLeftEmail && !email.isEmpty && !isEmailValid }

	func signUp(with accounts: AccountStore) {
		guard canContinue else { return }
		accounts.signUp(name: appleName, email: email, appleUserID: appleUserID)
	}

	/// Signs in with what Apple shared. Apple sends the name and the email
	/// only the first time someone uses it with the app; without the email,
	/// it keeps the name and leaves the email to type. Returns whether the
	/// person is now signed in.
	@discardableResult
	func signInWithApple(userID: String, name: PersonNameComponents?, email appleEmail: String?, accounts: AccountStore) -> Bool {
		appleUserID = userID
		appleName = name.map { PersonNameComponentsFormatter.localizedString(from: $0, style: .default) } ?? ""
		if let appleEmail, !appleEmail.isEmpty { email = appleEmail }
		guard canContinue else {
			appleKeptEmail = true
			return false
		}
		accounts.signUp(name: appleName, email: email, appleUserID: appleUserID)
		return true
	}
}
