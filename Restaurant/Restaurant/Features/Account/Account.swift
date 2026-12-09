import Foundation

/// The person ordering: a name and an email, from the sign-up form or from
/// Sign in with Apple, and a phone the courier can call, if they add one.
struct Account: Codable, Equatable {
	var name: String
	var email: String
	var phone: String
	/// The Apple ID's user identifier, for an account made with Sign in with
	/// Apple, so the app can tell when the person stops using it with the app.
	var appleUserID: String? = nil

	/// A name from the email's first part, "jane.doe@…" → "Jane Doe", for an
	/// account made without one: the email sign-in doesn't ask for it, and
	/// Apple shares it only the first time. It can be changed in the profile.
	static func name(fromEmail email: String) -> String {
		let local = email.split(separator: "@").first.map(String.init) ?? ""
		let words = local.split { ".-_+".contains($0) || $0.isNumber }
		let name = words.map { $0.prefix(1).uppercased() + $0.dropFirst().lowercased() }.joined(separator: " ")
		return name.isEmpty ? local : name
	}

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
