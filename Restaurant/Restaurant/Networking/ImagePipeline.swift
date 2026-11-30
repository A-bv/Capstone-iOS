import Foundation
import UIKit

/// Loads dish photos once and keeps them: in memory for scrolling, and on
/// disk through `URLCache` so photos already seen still show offline.
actor ImagePipeline {
	static let shared = ImagePipeline()

	enum Failure: Error {
		case undecodable
		/// The file is a picture of nothing: every pixel almost black. The
		/// feed has one (the Grilled Fish), so it's treated as missing.
		case blank
	}

	private let session: URLSession
	private let memory = NSCache<NSURL, UIImage>()

	init() {
		let configuration = URLSessionConfiguration.default
		configuration.urlCache = URLCache(memoryCapacity: 20_000_000, diskCapacity: 200_000_000)
		configuration.timeoutIntervalForRequest = 20
		session = URLSession(configuration: configuration)
		memory.countLimit = 60
	}

	func image(for url: URL) async throws -> UIImage {
		if let cached = memory.object(forKey: url as NSURL) {
			return cached
		}
		let data = try await data(for: url)
		guard let image = UIImage(data: data)?.preparingForDisplay() ?? UIImage(data: data) else {
			throw Failure.undecodable
		}
		guard !Self.isBlank(image) else { throw Failure.blank }
		memory.setObject(image, forKey: url as NSURL)
		return image
	}

	/// Asks the network, and falls back to the disk cache when it's down.
	private func data(for url: URL) async throws -> Data {
		do {
			return try await session.data(from: url).0
		} catch let error as URLError where error.code != .cancelled {
			let request = URLRequest(url: url, cachePolicy: .returnCacheDataDontLoad)
			return try await session.data(for: request).0
		}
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
