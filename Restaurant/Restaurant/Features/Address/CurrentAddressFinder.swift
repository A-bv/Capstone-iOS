import CoreLocation
import MapKit

/// Finds the street and city where the iPhone is, once, to fill in a new
/// delivery address. Asks for permission the first time; the location is
/// used for that one address and not kept.
@MainActor
final class CurrentAddressFinder: NSObject, CLLocationManagerDelegate {
	enum Failure: Error {
		case denied
		case notFound
	}

	private let manager = CLLocationManager()
	private var authorization: CheckedContinuation<Void, Error>?
	private var location: CheckedContinuation<CLLocation, Error>?

	override init() {
		super.init()
		manager.delegate = self
		manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
	}

	/// A new address with the street and city filled in, ready to complete.
	func currentAddress() async throws -> DeliveryAddress {
		try await authorize()
		let here = try await withCheckedThrowingContinuation { continuation in
			location = continuation
			manager.requestLocation()
		}
		return try await address(at: here)
	}

	private func authorize() async throws {
		switch manager.authorizationStatus {
		case .authorizedWhenInUse, .authorizedAlways:
			return
		case .notDetermined:
			try await withCheckedThrowingContinuation { continuation in
				authorization = continuation
				manager.requestWhenInUseAuthorization()
			}
		default:
			throw Failure.denied
		}
	}

	private func address(at location: CLLocation) async throws -> DeliveryAddress {
		if #available(iOS 26.0, *) {
			guard let request = MKReverseGeocodingRequest(location: location),
			      let item = try await request.mapItems.first,
			      let shortAddress = item.address?.shortAddress
			else { throw Failure.notFound }
			let city = item.addressRepresentations?.cityName ?? ""
			return DeliveryAddress(label: "", street: Self.street(from: shortAddress, city: city), details: "", city: city)
		} else {
			guard let place = try await CLGeocoder().reverseGeocodeLocation(location).first else { throw Failure.notFound }
			let street = [place.subThoroughfare, place.thoroughfare].compactMap { $0 }.joined(separator: " ")
			guard !street.isEmpty else { throw Failure.notFound }
			return DeliveryAddress(label: "", street: street, details: "", city: place.locality ?? "")
		}
	}

	/// MapKit's short address ends with the city ("225 S Wacker Dr, Chicago"),
	/// which has its own field, so it's taken off the street.
	nonisolated static func street(from shortAddress: String, city: String) -> String {
		let suffix = ", \(city)"
		guard !city.isEmpty, shortAddress.hasSuffix(suffix) else { return shortAddress }
		return String(shortAddress.dropLast(suffix.count))
	}

	// MARK: - CLLocationManagerDelegate

	nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
		let status = manager.authorizationStatus
		Task { @MainActor in
			guard let authorization, status != .notDetermined else { return }
			self.authorization = nil
			if status == .authorizedWhenInUse || status == .authorizedAlways {
				authorization.resume()
			} else {
				authorization.resume(throwing: Failure.denied)
			}
		}
	}

	nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
		guard let latest = locations.last else { return }
		Task { @MainActor in
			location?.resume(returning: latest)
			location = nil
		}
	}

	nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
		Task { @MainActor in
			location?.resume(throwing: error)
			location = nil
		}
	}
}
