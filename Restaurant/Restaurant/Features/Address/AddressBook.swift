import Foundation
import Observation

/// A place to deliver to, with what the courier needs to know there.
struct DeliveryAddress: Identifiable, Codable, Hashable {
	var id = UUID()
	/// "Home" or "Work" on addresses saved by earlier versions; empty now,
	/// since the street already names the address.
	var label: String = ""
	/// The number and the street.
	var street: String
	/// Apartment or floor, on addresses saved by earlier versions; they now
	/// go in the instructions.
	var details: String = ""
	var postalCode: String = ""
	var city: String
	/// Apartment, floor, gate code, where to leave it. Optional.
	var instructions: String = ""

	init(id: UUID = UUID(), label: String = "", street: String, details: String = "", postalCode: String = "", city: String, instructions: String = "") {
		self.id = id
		self.label = label
		self.street = street
		self.details = details
		self.postalCode = postalCode
		self.city = city
		self.instructions = instructions
	}

	/// Addresses saved by earlier versions have no postal code or instructions.
	init(from decoder: Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		id = try container.decode(UUID.self, forKey: .id)
		label = try container.decodeIfPresent(String.self, forKey: .label) ?? ""
		street = try container.decode(String.self, forKey: .street)
		details = try container.decodeIfPresent(String.self, forKey: .details) ?? ""
		postalCode = try container.decodeIfPresent(String.self, forKey: .postalCode) ?? ""
		city = try container.decode(String.self, forKey: .city)
		instructions = try container.decodeIfPresent(String.self, forKey: .instructions) ?? ""
	}

	/// "742 Lemon Grove Ave", for rows and receipts, with the apartment of an
	/// address saved by an earlier version.
	var summary: String {
		[street, details].map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }.joined(separator: ", ")
	}

	/// "60601 Chicago".
	var locality: String {
		[postalCode, city].map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }.joined(separator: " ")
	}

	var isComplete: Bool {
		!street.trimmingCharacters(in: .whitespaces).isEmpty && !city.trimmingCharacters(in: .whitespaces).isEmpty
	}
}

/// The saved delivery addresses and the one chosen for the next order, kept
/// on the device.
@MainActor
@Observable
final class AddressBook {
	private(set) var addresses: [DeliveryAddress] = []
	private(set) var selectedID: DeliveryAddress.ID?

	var selected: DeliveryAddress? {
		addresses.first { $0.id == selectedID } ?? addresses.first
	}

	private struct Saved: Codable {
		var addresses: [DeliveryAddress]
		var selectedID: DeliveryAddress.ID?
		/// One note for every address, in earlier versions.
		var courierNote: String?
	}

	private let store: DefaultsStore<Saved>

	init(defaults: UserDefaults = .standard) {
		store = DefaultsStore(key: "addressBook", defaults: defaults)
		if let saved = store.load() {
			addresses = saved.addresses
			selectedID = saved.selectedID
			// The old shared note moves onto the address it was used with.
			if let note = saved.courierNote, !note.isEmpty,
			   let index = addresses.firstIndex(where: { $0.id == (selectedID ?? addresses.first?.id) }),
			   addresses[index].instructions.isEmpty {
				addresses[index].instructions = note
				persist()
			}
		}
	}

	/// Saves a new address and makes it the one to deliver to.
	func add(_ address: DeliveryAddress) {
		guard address.isComplete else { return }
		addresses.append(address)
		selectedID = address.id
		persist()
	}

	func select(_ id: DeliveryAddress.ID) {
		guard addresses.contains(where: { $0.id == id }) else { return }
		selectedID = id
		persist()
	}

	func remove(_ id: DeliveryAddress.ID) {
		addresses.removeAll { $0.id == id }
		if selectedID == id { selectedID = addresses.first?.id }
		persist()
	}

	/// Forgets every address, when the account is deleted.
	func removeAll() {
		addresses = []
		selectedID = nil
		store.remove()
	}

	private func persist() {
		store.save(Saved(addresses: addresses, selectedID: selectedID))
	}
}

/// Checks a new address before it's saved. The restaurant delivers around
/// Chicago, so the postal code is a US ZIP code.
enum AddressValidator {
	/// The longest note a courier is asked to read.
	static let instructionsLimit = 200

	/// A number and a street name, such as "742 Lemon Grove Ave".
	static func isValidStreet(_ street: String) -> Bool {
		let trimmed = street.trimmingCharacters(in: .whitespaces)
		return trimmed.contains(where: \.isNumber)
			&& trimmed.filter(\.isLetter).count >= 2
			&& trimmed.count <= 100
	}

	/// Five digits, or ZIP+4 such as "60601-1234".
	static func isValidPostalCode(_ code: String) -> Bool {
		code.trimmingCharacters(in: .whitespaces).range(of: #"^\d{5}(-\d{4})?$"#, options: .regularExpression) != nil
	}

	/// Letters, with spaces, hyphens, apostrophes or periods between them,
	/// such as "St. Charles" or "O'Fallon".
	static func isValidCity(_ city: String) -> Bool {
		let trimmed = city.trimmingCharacters(in: .whitespaces)
		return trimmed.filter(\.isLetter).count >= 2
			&& trimmed.count <= 60
			&& trimmed.allSatisfy { $0.isLetter || " -'’.".contains($0) }
	}

	static func isValid(_ address: DeliveryAddress) -> Bool {
		isValidStreet(address.street)
			&& isValidPostalCode(address.postalCode)
			&& isValidCity(address.city)
			&& address.instructions.count <= instructionsLimit
	}
}
