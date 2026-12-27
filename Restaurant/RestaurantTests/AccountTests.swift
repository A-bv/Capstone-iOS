import Foundation
import Testing
@testable import Restaurant

@MainActor
struct AccountTests {
	private let defaults: UserDefaults
	private let appleUserID = MemorySecret()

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

	@Test func signUpKeepsTheNameAndEmailWithNoPhone() {
		let store = AccountStore(defaults: defaults, appleUserID: appleUserID)
		store.signUp(name: " Jane Doe ", email: "jane@example.com")

		#expect(store.isSignedIn)
		#expect(store.account?.name == "Jane Doe")
		#expect(store.account?.phone == "")
	}

	@Test func thePhoneIsOptionalButMustBeCallableWhenGiven() {
		#expect(ContactValidator.isValidOptionalPhone(""))
		#expect(ContactValidator.isValidOptionalPhone("(312) 555-0142"))
		#expect(!ContactValidator.isValidOptionalPhone("555"))
	}

	// MARK: - Sign-in form

	@Test func theFormNeedsOnlyAValidEmail() {
		let accounts = AccountStore(defaults: defaults, appleUserID: appleUserID)
		let form = OnboardingViewModel()
		form.email = "jane@"
		#expect(!form.canContinue)

		form.email = "jane@example.com"
		#expect(form.canContinue)
		form.signUp(with: accounts)
		#expect(accounts.account?.name == "Jane", "The name comes from the email, and can be changed in the profile")
	}

	@Test(arguments: [
		("jane.doe@example.com", "Jane Doe"),
		("JANE_DOE42@example.com", "Jane Doe"),
		("jdoe+food@example.com", "Jdoe Food"),
		("1234@example.com", "1234"),
	])
	func nameFromTheEmail(email: String, name: String) {
		#expect(Account.name(fromEmail: email) == name)
	}

	@Test func anAccountSavedWithoutANameGetsOneOnLaunch() {
		DefaultsStorage<Account>(key: "account", defaults: defaults).save(Account(name: "", email: "jane.doe@example.com", phone: ""))
		#expect(AccountStore(defaults: defaults, appleUserID: appleUserID).account?.name == "Jane Doe")
	}

	@Test func appleWithANameAndAnEmailSignsIn() {
		let accounts = AccountStore(defaults: defaults, appleUserID: appleUserID)
		let form = OnboardingViewModel()
		var name = PersonNameComponents()
		name.givenName = "Jane"
		name.familyName = "Doe"

		#expect(form.signInWithApple(userID: "001.apple", name: name, email: "jane@privaterelay.appleid.com", accounts: accounts))
		#expect(accounts.account?.name.contains("Jane") == true)
		#expect(accounts.account?.email == "jane@privaterelay.appleid.com")
		#expect(accounts.account?.appleUserID == "001.apple")
	}

	@Test func appleWithoutTheEmailLeavesItToTypeAndKeepsTheName() {
		let accounts = AccountStore(defaults: defaults, appleUserID: appleUserID)
		let form = OnboardingViewModel()
		var name = PersonNameComponents()
		name.givenName = "Jane"

		#expect(!form.signInWithApple(userID: "001.apple", name: name, email: nil, accounts: accounts))
		#expect(!accounts.isSignedIn)
		#expect(form.appleKeptEmail)

		form.email = "jane@example.com"
		form.signUp(with: accounts)
		#expect(accounts.account?.name == "Jane")
		#expect(accounts.account?.appleUserID == "001.apple")
	}

	@Test func accountSurvivesARelaunch() {
		AccountStore(defaults: defaults, appleUserID: appleUserID).signUp(name: "Jane", email: "jane@example.com")
		let relaunched = AccountStore(defaults: defaults, appleUserID: appleUserID)
		#expect(relaunched.account?.email == "jane@example.com")
	}

	// MARK: - Apple ID

	private var savedAccount: Account? { DefaultsStorage<Account>(key: "account", defaults: defaults).load() }

	@Test func theAppleIDIsKeptApartAndSurvivesARelaunch() {
		AccountStore(defaults: defaults, appleUserID: appleUserID).signUp(name: "Jane", email: "jane@example.com", appleUserID: "001.apple")

		#expect(savedAccount?.email == "jane@example.com")
		#expect(savedAccount?.appleUserID == nil, "It isn't in the settings any more")
		#expect(AccountStore(defaults: defaults, appleUserID: appleUserID).account?.appleUserID == "001.apple")
	}

	@Test func anAppleIDSavedByAnEarlierVersionIsMovedAndStaysSignedIn() {
		DefaultsStorage<Account>(key: "account", defaults: defaults).save(Account(name: "Jane", email: "jane@example.com", phone: "", appleUserID: "001.apple"))

		let store = AccountStore(defaults: defaults, appleUserID: appleUserID)

		#expect(store.account?.appleUserID == "001.apple")
		#expect(appleUserID.secret == "001.apple")
		#expect(savedAccount?.appleUserID == nil)
	}

	@Test func withoutAKeychainTheAppleIDStaysWithTheAccount() {
		appleUserID.isBroken = true
		AccountStore(defaults: defaults, appleUserID: appleUserID).signUp(name: "Jane", email: "jane@example.com", appleUserID: "001.apple")

		#expect(AccountStore(defaults: defaults, appleUserID: appleUserID).account?.appleUserID == "001.apple")
	}

	@Test func loggingOutOrSigningUpAgainForgetsTheAppleID() {
		let store = AccountStore(defaults: defaults, appleUserID: appleUserID)
		store.signUp(name: "Jane", email: "jane@example.com", appleUserID: "001.apple")
		store.logOut()
		#expect(appleUserID.secret == nil)

		// Left by an app deleted while signed in.
		_ = appleUserID.save("002.apple")
		store.signUp(name: "Sam", email: "sam@example.com")
		#expect(appleUserID.secret == nil)
	}

	@Test func logOutForgetsTheAccount() {
		let store = AccountStore(defaults: defaults, appleUserID: appleUserID)
		store.signUp(name: "Jane", email: "jane@example.com")
		store.logOut()

		#expect(!store.isSignedIn)
		#expect(AccountStore(defaults: defaults, appleUserID: appleUserID).account == nil)
	}

	@Test func migratesTheOldThreeKeyAccount() {
		defaults.set(true, forKey: "isLoggedInKey")
		defaults.set("Jane", forKey: "firstNameKey")
		defaults.set("Doe", forKey: "lastNameKey")
		defaults.set("jane@example.com", forKey: "emailKey")

		let store = AccountStore(defaults: defaults, appleUserID: appleUserID)

		#expect(store.account == Account(name: "Jane Doe", email: "jane@example.com", phone: ""))
		#expect(defaults.object(forKey: "firstNameKey") == nil, "The old keys are cleared once migrated")
	}

	// MARK: - Derived names

	@Test func initialsComeFromTheNameElseTheEmail() {
		#expect(Account(name: "Jane Doe", email: "jane@example.com", phone: "").initials == "JD")
		#expect(Account(name: "", email: "jane@example.com", phone: "").initials == "J")
	}
}
