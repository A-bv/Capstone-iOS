import Foundation
import Observation

/// A place to deliver to, such as "Home".
struct DeliveryAddress: Identifiable, Codable, Hashable {
	var id = UUID()
	var label: String
	var street: String
	/// Apartment, floor or building, optional.
	var details: String
	var city: String

	/// "742 Lemon Grove Ave, Apt 4B", for rows and receipts.
	var summary: String {
		[street, details].map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }.joined(separator: ", ")
	}

	var isComplete: Bool {
		!street.trimmingCharacters(in: .whitespaces).isEmpty && !city.trimmingCharacters(in: .whitespaces).isEmpty
	}
}

/// The saved delivery addresses, the one chosen for the next order and the
/// note for the courier, kept on the device.
@MainActor
@Observable
final class AddressBook {
	private(set) var addresses: [DeliveryAddress] = []
	private(set) var selectedID: DeliveryAddress.ID?
	var courierNote = "" {
		didSet { persist() }
	}

	var selected: DeliveryAddress? {
		addresses.first { $0.id == selectedID } ?? addresses.first
	}

	private struct Saved: Codable {
		var addresses: [DeliveryAddress]
		var selectedID: DeliveryAddress.ID?
		var courierNote: String
	}

	private let store: DefaultsStore<Saved>

	init(defaults: UserDefaults = .standard) {
		store = DefaultsStore(key: "addressBook", defaults: defaults)
		if let saved = store.load() {
			addresses = saved.addresses
			selectedID = saved.selectedID
			courierNote = saved.courierNote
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
		courierNote = ""
		store.remove()
	}

	private func persist() {
		store.save(Saved(addresses: addresses, selectedID: selectedID, courierNote: courierNote))
	}
}
