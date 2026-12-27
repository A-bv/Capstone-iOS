import Foundation
import OSLog

/// Saves one Codable value in `UserDefaults` under a key. The account, the
/// addresses and the order history are small and belong to this device only,
/// so they don't need a database. What must stay private goes to the Keychain. The privacy manifest already declares the
/// `UserDefaults` reason (CA92.1: the app's own data).
struct DefaultsStorage<Value: Codable> {
	let key: String
	let defaults: UserDefaults

	private static var logger: Logger {
		Logger(subsystem: Bundle.main.bundleIdentifier ?? "Restaurant", category: "DefaultsStorage")
	}

	init(key: String, defaults: UserDefaults = .standard) {
		self.key = key
		self.defaults = defaults
	}

	func load() -> Value? {
		guard let data = defaults.data(forKey: key) else { return nil }
		do {
			return try JSONDecoder().decode(Value.self, from: data)
		} catch {
			Self.logger.error("Could not read \(key, privacy: .public): \(error.localizedDescription, privacy: .public)")
			return nil
		}
	}

	func save(_ value: Value) {
		do {
			defaults.set(try JSONEncoder().encode(value), forKey: key)
		} catch {
			Self.logger.error("Could not save \(key, privacy: .public): \(error.localizedDescription, privacy: .public)")
		}
	}

	func remove() {
		defaults.removeObject(forKey: key)
	}
}
