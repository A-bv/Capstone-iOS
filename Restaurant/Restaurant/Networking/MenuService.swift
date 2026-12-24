import Foundation

/// A typed failure so the view model can tell a decoding problem (bad data)
/// apart from a connection problem and show the right message.
enum MenuServiceError: Error {
	case decoding
}

/// Fetches the raw menu items from the feed. A protocol so the view model can
/// be tested against a canned list instead of the live API.
protocol MenuService: Sendable {
	func fetchMenu() async throws -> [MenuItem]
}

struct MenuServiceImpl: MenuService {
	private let endpoint = URL(string: "https://raw.githubusercontent.com/Meta-Mobile-Developer-PC/Working-With-Data-API/main/menu.json")!
	private let session: DataSession

	init(session: DataSession = MenuServiceImpl.defaultSession) {
		self.session = session
	}

	/// A session with a shorter request timeout than URLSession.shared's 60s.
	private static let defaultSession: DataSession = {
		let config = URLSessionConfiguration.default
		config.timeoutIntervalForRequest = 15
		config.timeoutIntervalForResource = 30
		return URLSession(configuration: config)
	}()

	func fetchMenu() async throws -> [MenuItem] {
		let data = try await fetchWithRetry()
		do {
			return try JSONDecoder().decode(MenuList.self, from: data).menu
		} catch {
			throw MenuServiceError.decoding
		}
	}

	/// One retry on a transient blip (a brief drop, a busy server), failing
	/// fast on cancellation or a lasting error such as being offline.
	private func fetchWithRetry() async throws -> Data {
		do {
			return try await session.fetchData(from: endpoint)
		} catch where Self.isTransient(error) && !Task.isCancelled {
			try? await Task.sleep(for: .milliseconds(500))
			return try await session.fetchData(from: endpoint)
		}
	}

	private static func isTransient(_ error: any Error) -> Bool {
		switch error {
		case let error as URLError:
			[.timedOut, .networkConnectionLost, .cannotConnectToHost, .dnsLookupFailed].contains(error.code)
		case let error as HTTPStatusError:
			error.isTransient
		default:
			false
		}
	}
}
