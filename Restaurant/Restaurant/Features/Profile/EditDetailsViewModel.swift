import Foundation
import Observation

/// The personal details form: an optional name, the email and the phone.
/// Saving is offered only once something changed and both contacts are
/// valid. A guest who saves here gets an account.
@MainActor
@Observable
final class EditDetailsViewModel {
	var name: String
	var email: String
	var phone: String
	var hasLeftEmail = false
	var hasLeftPhone = false
	/// True right after saving, until the next edit, for the button's "Saved".
	private(set) var justSaved = false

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
	var canSave: Bool { isDirty && ContactValidator.isValidEmail(email) && ContactValidator.isValidPhone(phone) }
	var showsEmailError: Bool { hasLeftEmail && !email.isEmpty && !ContactValidator.isValidEmail(email) }
	var showsPhoneError: Bool { hasLeftPhone && !phone.isEmpty && !ContactValidator.isValidPhone(phone) }

	func save(to accounts: AccountStore) {
		guard canSave else { return }
		let account = edited
		accounts.update(account)
		saved = account
		justSaved = true
	}

	/// Called on every edit, so "Saved" turns back into "Save changes".
	func didEdit() {
		justSaved = false
	}
}

private extension String {
	var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
