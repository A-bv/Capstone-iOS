import Foundation
import Testing
@testable import Restaurant

@MainActor
struct AccountTests {
	private let defaults: UserDefaults

	init() {
		let suite = "AccountTests-\(UUID().uuidString)"
		defaults = UserDefaults(suiteName: suite)!
		defaults.removePersistentDomain(forName: suite)
	}

	// MARK: - Validation

	@Test(arguments: ["jane@example.com", "a+b@sub.domain.co", " jane@example.com "])
	func acceptsValidEmails(_ email: String) {
		#expect(ContactValidator.isValidEmail(email))
	}

	@Test(arguments: ["", "not-an-email", "missing@domain", "@example.com", "jane@example.c"])
	func rejectsInvalidEmails(_ email: String) {
		#expect(!ContactValidator.isValidEmail(email))
	}

	@Test(arguments: ["(312) 555-0142", "+33 6 12 34 56 78", "3125550142"])
	func acceptsPhoneNumbersWhateverTheirPunctuation(_ phone: String) {
		#expect(ContactValidator.isValidPhone(phone))
	}

	@Test(arguments: ["", "555-0142", "1234567890123456"])
	func rejectsPhoneNumbersTooShortOrTooLong(_ phone: String) {
		#expect(!ContactValidator.isValidPhone(phone))
	}

	// MARK: - Store

	@Test func signUpNeedsNoName() {
		let store = AccountStore(defaults: defaults)
		store.signUp(email: "jane@example.com", phone: "(312) 555-0142")

		#expect(store.isSignedIn)
		#expect(store.account?.name == "")
		#expect(store.account?.firstName == nil)
	}

	@Test func accountSurvivesARelaunch() {
		AccountStore(defaults: defaults).signUp(email: "jane@example.com", phone: "3125550142")
		let relaunched = AccountStore(defaults: defaults)
		#expect(relaunched.account?.email == "jane@example.com")
	}

	@Test func logOutForgetsTheAccount() {
		let store = AccountStore(defaults: defaults)
		store.signUp(email: "jane@example.com", phone: "3125550142")
		store.logOut()

		#expect(!store.isSignedIn)
		#expect(AccountStore(defaults: defaults).account == nil)
	}

	@Test func migratesTheOldThreeKeyAccount() {
		defaults.set(true, forKey: "isLoggedInKey")
		defaults.set("Jane", forKey: "firstNameKey")
		defaults.set("Doe", forKey: "lastNameKey")
		defaults.set("jane@example.com", forKey: "emailKey")

		let store = AccountStore(defaults: defaults)

		#expect(store.account == Account(name: "Jane Doe", email: "jane@example.com", phone: ""))
		#expect(defaults.object(forKey: "firstNameKey") == nil, "The old keys are cleared once migrated")
	}

	// MARK: - Derived names

	@Test func initialsComeFromTheNameElseTheEmail() {
		#expect(Account(name: "Jane Doe", email: "jane@example.com", phone: "").initials == "JD")
		#expect(Account(name: "", email: "jane@example.com", phone: "").initials == "J")
	}
}
