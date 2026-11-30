import Foundation
import Observation

/// The sign-up form: an email for receipts and a phone for the courier.
/// Errors only show once the person has left a field, not while they type.
@MainActor
@Observable
final class OnboardingViewModel {
	var email = ""
	var phone = ""
	var hasLeftEmail = false
	var hasLeftPhone = false

	var isEmailValid: Bool { ContactValidator.isValidEmail(email) }
	var isPhoneValid: Bool { ContactValidator.isValidPhone(phone) }
	var canContinue: Bool { isEmailValid && isPhoneValid }

	var showsEmailError: Bool { hasLeftEmail && !email.isEmpty && !isEmailValid }
	var showsPhoneError: Bool { hasLeftPhone && !phone.isEmpty && !isPhoneValid }

	func signUp(with accounts: AccountStore) {
		guard canContinue else { return }
		accounts.signUp(email: email, phone: phone)
	}
}
