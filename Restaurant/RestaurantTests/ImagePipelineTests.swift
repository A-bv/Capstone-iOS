import Foundation
import os
import Testing
import UIKit
@testable import Restaurant

struct ImagePipelineTests {
	// MARK: - Links

	@Test func githubPageLinksLoadFromRawContent() {
		let page = URL(string: "https://github.com/Meta-Mobile-Developer-PC/Working-With-Data-API/blob/main/images/lemonDessert%202.jpg?raw=true")!
		let direct = "https://raw.githubusercontent.com/Meta-Mobile-Developer-PC/Working-With-Data-API/main/images/lemonDessert%202.jpg"

		#expect(ImagePipeline.directURL(for: page).absoluteString == direct)
	}

	@Test func otherLinksAreLeftAlone() {
		let url = URL(string: "https://example.com/photos/pasta.jpg")!
		#expect(ImagePipeline.directURL(for: url) == url)
	}

	// MARK: - Decoding

	@Test func largePhotosAreDecodedSmaller() throws {
		let data = try #require(photo(of: .systemYellow, width: 4000, height: 2000).jpegData(compressionQuality: 0.5))
		let image = try #require(ImagePipeline.downsampled(data, maxPixelSize: 1000))

		#expect(image.cgImage?.width == 1000)
		#expect(image.cgImage?.height == 500)
	}

	@Test func aBlackPhotoCountsAsMissing() {
		#expect(ImagePipeline.isBlank(photo(of: .black)))
		#expect(!ImagePipeline.isBlank(photo(of: .systemYellow)))
	}

	// MARK: - Loading

	@Test func anErrorPageIsNotAPhoto() async {
		let url = uniqueURL()
		StubURLProtocol.reply(to: url, status: 503, data: Data("<html>Busy</html>".utf8))

		await #expect(throws: HTTPStatusError(status: 503)) {
			try await pipeline().image(for: url)
		}
	}

	@Test func aRefusedPhotoShowsTheSavedCopy() async throws {
		let url = uniqueURL()
		let saved = try #require(photo(of: .systemYellow).jpegData(compressionQuality: 0.8))
		let cache = URLCache(memoryCapacity: 5_000_000, diskCapacity: 0)
		let response = try #require(HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: ["Content-Type": "image/jpeg"]))
		cache.storeCachedResponse(CachedURLResponse(response: response, data: saved), for: URLRequest(url: url))
		StubURLProtocol.reply(to: url, status: 503, data: Data())

		let image = try await pipeline(cache: cache).image(for: url)

		#expect(image.cgImage?.width == 40)
	}

	// MARK: - Several views, one photo

	@Test(.timeLimit(.minutes(1)))
	func twoViewsAskingAtOnceDownloadThePhotoOnce() async throws {
		let url = try heldPhoto()
		let pipeline = pipeline()
		let views = [Task { try await pipeline.image(for: url) }, Task { try await pipeline.image(for: url) }]
		await StubURLProtocol.waitForRequest(to: url)
		// Time for the second view to ask too.
		try await Task.sleep(for: .milliseconds(200))
		StubURLProtocol.release(url)

		for view in views { #expect(try await view.value.cgImage?.width == 40) }
		#expect(StubURLProtocol.requestCount(to: url) == 1)
	}

	@Test(.timeLimit(.minutes(1)), arguments: [0, 1])
	func aViewThatGoesAwayLeavesThePhotoToTheOther(leaving: Int) async throws {
		let url = try heldPhoto()
		let pipeline = pipeline()
		let views = [Task { try await pipeline.image(for: url) }, Task { try await pipeline.image(for: url) }]
		await StubURLProtocol.waitForRequest(to: url)
		try await Task.sleep(for: .milliseconds(200))
		views[leaving].cancel()
		try await Task.sleep(for: .milliseconds(100))
		StubURLProtocol.release(url)

		#expect(try await views[1 - leaving].value.cgImage?.width == 40)
		await #expect(throws: CancellationError.self) { try await views[leaving].value }
	}

	@Test(.timeLimit(.minutes(1)))
	func aDownloadNobodyWaitsForStopsAndStartsAgainWhenAsked() async throws {
		let url = try heldPhoto()
		let pipeline = pipeline()
		let view = Task { try await pipeline.image(for: url) }
		await StubURLProtocol.waitForRequest(to: url)
		view.cancel()
		// Ends although the photo never came: the download was stopped.
		await #expect(throws: CancellationError.self) { try await view.value }

		StubURLProtocol.release(url)
		#expect(try await pipeline.image(for: url).cgImage?.width == 40)
		#expect(StubURLProtocol.requestCount(to: url) == 2)
	}

	@Test func aFailedDownloadIsTriedAgainNextTime() async throws {
		let url = uniqueURL()
		let pipeline = pipeline()
		StubURLProtocol.reply(to: url, status: 503, data: Data())
		await #expect(throws: HTTPStatusError(status: 503)) { try await pipeline.image(for: url) }

		StubURLProtocol.reply(to: url, status: 200, data: try #require(photo(of: .systemYellow).jpegData(compressionQuality: 0.8)))
		#expect(try await pipeline.image(for: url).cgImage?.width == 40)
	}

	// MARK: - Helpers

	/// A photo whose download doesn't end before `StubURLProtocol.release`.
	private func heldPhoto() throws -> URL {
		let url = uniqueURL()
		StubURLProtocol.reply(to: url, status: 200, data: try #require(photo(of: .systemYellow).jpegData(compressionQuality: 0.8)), isHeld: true)
		return url
	}

	private func pipeline(cache: URLCache = URLCache(memoryCapacity: 5_000_000, diskCapacity: 0)) -> ImagePipeline {
		let configuration = URLSessionConfiguration.ephemeral
		configuration.protocolClasses = [StubURLProtocol.self]
		configuration.urlCache = cache
		return ImagePipeline(configuration: configuration)
	}

	private func uniqueURL() -> URL {
		URL(string: "https://photos.test/\(UUID().uuidString).jpg")!
	}

	private func photo(of color: UIColor, width: CGFloat = 40, height: CGFloat = 40) -> UIImage {
		let format = UIGraphicsImageRendererFormat()
		format.scale = 1
		return UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format).image { context in
			color.setFill()
			context.fill(CGRect(x: 0, y: 0, width: width, height: height))
		}
	}
}

/// Answers requests from a table instead of the network, by URL, so tests
/// running at the same time don't share replies. A request that may only use
/// the cache gets the saved copy the system hands over, as HTTP does.
final class StubURLProtocol: URLProtocol, @unchecked Sendable {
	private struct Reply {
		let status: Int
		let data: Data
		/// Whether requests wait for `release` before they're answered.
		var isHeld = false
		var requestCount = 0
		var waiting: [StubURLProtocol] = []
	}

	private static let replies = OSAllocatedUnfairLock<[URL: Reply]>(initialState: [:])

	static func reply(to url: URL, status: Int, data: Data, isHeld: Bool = false) {
		replies.withLock { $0[url] = Reply(status: status, data: data, isHeld: isHeld) }
	}

	static func requestCount(to url: URL) -> Int {
		replies.withLock { $0[url]?.requestCount ?? 0 }
	}

	static func waitForRequest(to url: URL) async {
		while requestCount(to: url) == 0, !Task.isCancelled { try? await Task.sleep(for: .milliseconds(10)) }
	}

	/// Answers the requests held so far, and the next ones at once.
	static func release(_ url: URL) {
		let waiting = replies.withLock { replies in
			defer {
				replies[url]?.isHeld = false
				replies[url]?.waiting = []
			}
			return replies[url]?.waiting ?? []
		}
		waiting.forEach { $0.answer() }
	}

	override static func canInit(with request: URLRequest) -> Bool { true }
	override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }

	override func startLoading() {
		guard let client, let url = request.url else { return }
		if request.cachePolicy == .returnCacheDataDontLoad {
			if let cachedResponse {
				client.urlProtocol(self, didReceive: cachedResponse.response, cacheStoragePolicy: .notAllowed)
				client.urlProtocol(self, didLoad: cachedResponse.data)
				client.urlProtocolDidFinishLoading(self)
			} else {
				client.urlProtocol(self, didFailWithError: URLError(.resourceUnavailable))
			}
			return
		}
		let isHeld = Self.replies.withLock { replies in
			replies[url]?.requestCount += 1
			guard replies[url]?.isHeld == true else { return false }
			replies[url]?.waiting.append(self)
			return true
		}
		if !isHeld { answer() }
	}

	private func answer() {
		guard let client, let url = request.url else { return }
		guard let reply = Self.replies.withLock({ $0[url] }),
		      let response = HTTPURLResponse(url: url, statusCode: reply.status, httpVersion: "HTTP/1.1", headerFields: nil)
		else {
			client.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
			return
		}
		client.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
		client.urlProtocol(self, didLoad: reply.data)
		client.urlProtocolDidFinishLoading(self)
	}

	override func stopLoading() {}
}
