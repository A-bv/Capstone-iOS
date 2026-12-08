import Foundation
import Observation

/// The personal details form: the name, the email and an optional phone.
/// Saving is offered only once something changed and the details are
/// valid.
@MainActor
@Observable
final class EditDetailsViewModel {
	var name: String
	var email: String
	var phone: String
	var hasLeftEmail = false
	var hasLeftPhone = false

	private var saved: Account?

	init(account: Account?) {
		saved = account
		name = account?.name ?? ""
		email = account?.email ?? ""
		phone = account?.phone ?? ""
	}

	private var edited: Account {
		Account(name: name.trimmed, email: email.trimmed, phone: phone.trimmed)
	}

	var isDirty: Bool { edited != saved }
	var canSave: Bool {
		isDirty && ContactValidator.isValidName(name) && ContactValidator.isValidEmail(email) && ContactValidator.isValidOptionalPhone(phone)
	}
	var showsNameError: Bool { !ContactValidator.isValidName(name) }
	var showsEmailError: Bool { hasLeftEmail && !email.isEmpty && !ContactValidator.isValidEmail(email) }
	var showsPhoneError: Bool { hasLeftPhone && !phone.isEmpty && !ContactValidator.isValidPhone(phone) }

	func save(to accounts: AccountStore) {
		guard canSave else { return }
		let account = edited
		accounts.update(account)
		saved = account
	}
}

private extension String {
	var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
