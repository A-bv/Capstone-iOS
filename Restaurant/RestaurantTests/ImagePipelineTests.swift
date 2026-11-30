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

		await #expect(throws: ImagePipeline.Failure.unavailable(status: 503)) {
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

	// MARK: - Helpers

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
final class StubURLProtocol: URLProtocol {
	private struct Reply {
		let status: Int
		let data: Data
	}

	private static let replies = OSAllocatedUnfairLock<[URL: Reply]>(initialState: [:])

	static func reply(to url: URL, status: Int, data: Data) {
		replies.withLock { $0[url] = Reply(status: status, data: data) }
	}

	override class func canInit(with request: URLRequest) -> Bool { true }
	override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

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
