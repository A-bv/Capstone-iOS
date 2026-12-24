import Foundation

/// The one piece of `URLSession` the service needs. Stated as a protocol so a
/// test can hand the service a fake session and exercise it without a network.
protocol DataSession: Sendable {
	func fetchData(from url: URL) async throws -> Data
}

/// The server answered, but with an error such as 404 or 500.
struct HTTPStatusError: Error, Equatable {
	let status: Int

	/// The server's own trouble or too many requests: worth another try,
	/// unlike a missing page.
	var isTransient: Bool { status == 429 || (500..<600).contains(status) }
}

extension URLSession: DataSession {
	func fetchData(from url: URL) async throws -> Data {
		let (data, response) = try await data(from: url)
		if let response = response as? HTTPURLResponse, !(200..<300).contains(response.statusCode) {
			throw HTTPStatusError(status: response.statusCode)
		}
		return data
	}
}
