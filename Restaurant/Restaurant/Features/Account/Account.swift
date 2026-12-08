import Foundation

/// The person ordering: a name and an email, from the sign-up form or from
/// Sign in with Apple, and a phone the courier can call, if they add one.
struct Account: Codable, Equatable {
	var name: String
	var email: String
	var phone: String

	/// Up to two initials from the name, else the first letter of the email.
	var initials: String {
		let words = name.split(separator: " ").prefix(2)
		let fromName = words.compactMap(\.first).map(String.init).joined()
		if !fromName.isEmpty { return fromName.uppercased() }
		return email.first.map { String($0).uppercased() } ?? "?"
	}
}

/// Checks what the user types before it's saved.
enum ContactValidator {
	static func isValidEmail(_ email: String) -> Bool {
		let trimmed = email.trimmingCharacters(in: .whitespaces)
		return trimmed.range(of: #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,64}$"#, options: .regularExpression) != nil
	}

	/// A phone number a courier can call: 10 to 15 digits, whatever the
	/// spaces, dashes or brackets around them.
	static func isValidPhone(_ phone: String) -> Bool {
		let digits = phone.filter(\.isNumber)
		return (10...15).contains(digits.count)
	}

	/// The phone is optional: empty, or a number a courier can call.
	static func isValidOptionalPhone(_ phone: String) -> Bool {
		phone.trimmingCharacters(in: .whitespaces).isEmpty || isValidPhone(phone)
	}

	static func isValidName(_ name: String) -> Bool {
		!name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
	}
}
