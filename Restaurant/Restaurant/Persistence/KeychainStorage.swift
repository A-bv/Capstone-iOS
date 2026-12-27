import Foundation
import OSLog
import Security

/// Keeps one short private text, such as the Apple ID's user identifier.
/// A protocol so tests keep it in memory: without code signing, as on the CI,
/// an app has no Keychain.
protocol SecretStoring {
	func load() -> String?
	/// Replaces what was saved, or erases it with nil.
	/// - Returns: Whether the change was made.
	func save(_ secret: String?) -> Bool
}

/// Keeps it in the Keychain, which is encrypted. It outlives a deleted app:
/// signing up again replaces it.
struct KeychainStorage: SecretStoring {
	let key: String

	private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "Restaurant", category: "KeychainStorage")

	private var item: [CFString: Any] {
		[
			kSecClass: kSecClassGenericPassword,
			kSecAttrService: Bundle.main.bundleIdentifier ?? "Restaurant",
			kSecAttrAccount: key,
		]
	}

	func load() -> String? {
		var result: CFTypeRef?
		let status = SecItemCopyMatching(item.merging([kSecReturnData: true]) { $1 } as CFDictionary, &result)
		guard succeeded(status), let data = result as? Data else { return nil }
		return String(data: data, encoding: .utf8)
	}

	func save(_ secret: String?) -> Bool {
		guard succeeded(SecItemDelete(item as CFDictionary)) else { return false }
		guard let secret else { return true }
		let new = item.merging([
			kSecValueData: Data(secret.utf8),
			kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlock,
		]) { $1 }
		return succeeded(SecItemAdd(new as CFDictionary, nil))
	}

	/// Nothing saved yet isn't a failure.
	private func succeeded(_ status: OSStatus) -> Bool {
		if status == errSecSuccess || status == errSecItemNotFound { return true }
		Self.logger.error("Keychain error \(status) for \(key, privacy: .public)")
		return false
	}
}
