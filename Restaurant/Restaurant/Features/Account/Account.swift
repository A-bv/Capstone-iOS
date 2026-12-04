import Foundation

/// The person ordering. Only the email (for receipts) and the phone (for the
/// courier) are required; the name is optional and only used to greet them.
struct Account: Codable, Equatable {
	var name: String
	var email: String
	var phone: String

	/// The first word of the name, for "Good evening, Jane", or nil without a name.
	var firstName: String? {
		name.split(separator: " ").first.map(String.init)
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
}
