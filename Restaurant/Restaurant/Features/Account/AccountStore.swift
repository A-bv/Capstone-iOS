import Foundation
import Observation

/// Keeps the account on the device. Signing up, with the form or with Apple,
/// editing details, logging out and deleting the account all go through it,
/// so every screen sees the change.
@MainActor
@Observable
final class AccountStore {
	private(set) var account: Account?
	/// Set by "Just browsing": the menu opens without an account, and signing
	/// in is asked for at payment. Not saved, so a relaunch asks again.
	private(set) var isGuest = false

	var isSignedIn: Bool { account != nil }
	var canBrowse: Bool { isSignedIn || isGuest }

	func continueAsGuest() {
		isGuest = true
	}

	private let store: DefaultsStore<Account>
	private let defaults: UserDefaults

	init(defaults: UserDefaults = .standard) {
		self.defaults = defaults
		self.store = DefaultsStore(key: "account", defaults: defaults)
		self.account = (store.load() ?? Self.migrateLegacyAccount(from: defaults)).map(Self.named)
		if let account { store.save(account) }
	}

	func signUp(name: String, email: String, phone: String = "", appleUserID: String? = nil) {
		save(Account(
			name: name.trimmingCharacters(in: .whitespacesAndNewlines),
			email: email.trimmingCharacters(in: .whitespaces),
			phone: phone.trimmingCharacters(in: .whitespaces),
			appleUserID: appleUserID
		))
	}

	func update(_ account: Account) {
		save(account)
	}

	/// Leaves the account on the device's next sign-up screen. Nothing else is
	/// kept, since the app has no server to sign back in with.
	func logOut() {
		account = nil
		isGuest = false
		store.remove()
	}

	private func save(_ account: Account) {
		let account = Self.named(account)
		self.account = account
		isGuest = false
		store.save(account)
	}

	/// Every account has a name: without one, it's made from the email.
	private static func named(_ account: Account) -> Account {
		guard !ContactValidator.isValidName(account.name) else { return account }
		var named = account
		named.name = Account.name(fromEmail: account.email)
		return named
	}

	// MARK: - Migration

	private enum LegacyKey {
		static let firstName = "firstNameKey"
		static let lastName = "lastNameKey"
		static let email = "emailKey"
		static let isLoggedIn = "isLoggedInKey"
	}

	/// Earlier versions saved a first name, a last name and an email under
	/// separate keys. Turn them into an account, with no phone, so people who
	/// signed up then stay signed in.
	private static func migrateLegacyAccount(from defaults: UserDefaults) -> Account? {
		defer {
			[LegacyKey.firstName, LegacyKey.lastName, LegacyKey.email, LegacyKey.isLoggedIn]
				.forEach(defaults.removeObject(forKey:))
		}
		guard defaults.bool(forKey: LegacyKey.isLoggedIn),
			  let email = defaults.string(forKey: LegacyKey.email), !email.isEmpty else { return nil }
		let name = [defaults.string(forKey: LegacyKey.firstName), defaults.string(forKey: LegacyKey.lastName)]
			.compactMap { $0 }
			.filter { !$0.isEmpty }
			.joined(separator: " ")
		return Account(name: name, email: email, phone: "")
	}
}
