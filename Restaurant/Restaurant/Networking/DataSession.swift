import Foundation

/// The one piece of `URLSession` the service needs. Stated as a protocol so a
/// test can hand the service a fake session and exercise it without a network.
protocol DataSession: Sendable {
	func fetchData(from url: URL) async throws -> Data
}

extension URLSession: DataSession {
	func fetchData(from url: URL) async throws -> Data {
		try await data(from: url).0
	}
}
