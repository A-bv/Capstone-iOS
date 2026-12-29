import Foundation
import ImageIO
import UIKit

/// Loads a dish photo. The app passes `ImagePipeline` to the screens through
/// the environment, so tests and previews can pass their own.
protocol ImageLoading: Sendable {
	func image(for url: URL) async throws -> UIImage
}

/// Loads dish photos once and keeps them: in memory for scrolling, and on
/// disk through `URLCache` so photos already seen still show offline or when
/// the server refuses.
actor ImagePipeline: ImageLoading {

	enum Failure: Error, Equatable {
		case undecodable
		/// The file is a picture of nothing: every pixel almost black. The
		/// feed has two (the Grilled Fish and the Lemon Dessert), so they're
		/// treated as missing.
		case blank
	}

	/// The longest side a photo is decoded at. The largest one it fills, the
	/// dish screen's, is under 2000 pixels tall on any iPhone, and the feed's
	/// own files are up to 5760 pixels wide: 88 MB each once decoded in full.
	static let maxPixelSize = 2000

	/// A photo on its way, and how many callers wait for it.
	private struct Download {
		let task: Task<UIImage, any Error>
		var waiting = 0
	}

	private let session: URLSession
	private let memory = NSCache<NSURL, UIImage>()
	private var downloads: [URL: Download] = [:]

	init(configuration: URLSessionConfiguration = ImagePipeline.standardConfiguration()) {
		session = URLSession(configuration: configuration)
		memory.totalCostLimit = 150_000_000
	}

	static func standardConfiguration() -> URLSessionConfiguration {
		let configuration = URLSessionConfiguration.default
		configuration.urlCache = URLCache(memoryCapacity: 20_000_000, diskCapacity: 200_000_000)
		configuration.timeoutIntervalForRequest = 20
		return configuration
	}

	func image(for url: URL) async throws -> UIImage {
		let url = Self.directURL(for: url)
		if let cached = memory.object(forKey: url as NSURL) {
			return cached
		}
		// Callers asking for the same photo at once share one download.
		var download = downloads[url] ?? Download(task: Task { try await self.download(url) })
		download.waiting += 1
		downloads[url] = download
		let task = download.task
		let result = await withTaskCancellationHandler {
			await task.result
		} onCancel: {
			Task { await self.stopWaiting(for: task, from: url) }
		}
		if downloads[url]?.task == task { downloads[url] = nil }
		try Task.checkCancellation()
		return try result.get()
	}

	/// Cancels the download only once nobody waits for it any more.
	private func stopWaiting(for task: Task<UIImage, any Error>, from url: URL) {
		guard var download = downloads[url], download.task == task else { return }
		download.waiting -= 1
		downloads[url] = download.waiting > 0 ? download : nil
		if download.waiting == 0 { task.cancel() }
	}

	private func download(_ url: URL) async throws -> UIImage {
		let data = try await data(for: url)
		guard let image = Self.downsampled(data, maxPixelSize: Self.maxPixelSize) else {
			throw Failure.undecodable
		}
		guard !Self.isBlank(image) else { throw Failure.blank }
		let cost = image.cgImage.map { $0.bytesPerRow * $0.height } ?? 0
		memory.setObject(image, forKey: url as NSURL, cost: cost)
		return image
	}

	/// Asks the network, and falls back to the copy saved on disk when the
	/// network is down or the server answers with an error.
	private func data(for url: URL) async throws -> Data {
		do {
			return try await session.fetchData(from: url)
		} catch where !Task.isCancelled {
			let request = URLRequest(url: url, cachePolicy: .returnCacheDataDontLoad)
			guard let saved = try? await session.data(for: request).0 else { throw error }
			return saved
		}
	}

	/// The feed links its photos through github.com pages
	/// (`github.com/owner/repo/blob/main/x.jpg?raw=true`), which only redirect
	/// to raw.githubusercontent.com and are refused when github.com is busy.
	/// Asking raw.githubusercontent.com directly skips the redirect.
	static func directURL(for url: URL) -> URL {
		let parts = url.pathComponents
		guard url.host() == "github.com", parts.count > 5, parts[3] == "blob" else { return url }
		var components = URLComponents()
		components.scheme = "https"
		components.host = "raw.githubusercontent.com"
		components.path = "/" + (parts[1...2] + parts[4...]).joined(separator: "/")
		return components.url ?? url
	}

	/// Decodes the photo at no more than `maxPixelSize` on its longest side,
	/// without ever holding the full-size bitmap.
	static func downsampled(_ data: Data, maxPixelSize: Int) -> UIImage? {
		let sourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary
		guard let source = CGImageSourceCreateWithData(data as CFData, sourceOptions) else { return nil }
		let thumbnailOptions = [
			kCGImageSourceCreateThumbnailFromImageAlways: true,
			kCGImageSourceCreateThumbnailWithTransform: true,
			kCGImageSourceShouldCacheImmediately: true,
			kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
		] as CFDictionary
		guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbnailOptions) else { return nil }
		return UIImage(cgImage: image)
	}

	/// Shrinks the picture to 8 by 8 pixels and checks whether any is lighter
	/// than near-black.
	static func isBlank(_ image: UIImage) -> Bool {
		guard let cgImage = image.cgImage else { return false }
		let side = 8
		var pixels = [UInt8](repeating: 0, count: side * side * 4)
		let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
			guard let context = CGContext(
				data: buffer.baseAddress,
				width: side,
				height: side,
				bitsPerComponent: 8,
				bytesPerRow: side * 4,
				space: CGColorSpaceCreateDeviceRGB(),
				bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
			) else { return false }
			context.interpolationQuality = .medium
			context.draw(cgImage, in: CGRect(x: 0, y: 0, width: side, height: side))
			return true
		}
		guard drawn else { return false }
		let brightest = stride(from: 0, to: pixels.count, by: 4).map { index in
			max(pixels[index], pixels[index + 1], pixels[index + 2])
		}.max() ?? 0
		return brightest < 12
	}
}
