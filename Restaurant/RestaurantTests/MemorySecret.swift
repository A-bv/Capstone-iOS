@testable import Restaurant

/// Stands in for the Keychain, which only a signed app has.
final class MemorySecret: SecretStoring {
	private(set) var secret: String?
	/// As a Keychain that can't be written.
	var isBroken = false

	func load() -> String? { secret }

	func save(_ secret: String?) -> Bool {
		guard !isBroken else { return false }
		self.secret = secret
		return true
	}
}
