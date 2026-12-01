import AppKit
import CoreGraphics

// Draws the app icons (default, dark, tinted) and the launch logo (light,
// dark) from the logo's lemon and banner.
//
// Usage, from the repository root:
//   swift scripts/make-icons.swift \
//     Restaurant/Restaurant/Assets.xcassets/LemonMark.imageset/lemon-mark.png \
//     Restaurant/Restaurant/Assets.xcassets/littleLemonBanner.imageset/littleLemonBanner.jpg \
//     <output folder>
// then copy AppIcon*.png into AppIcon.appiconset and LaunchLogo*.png into
// LaunchLogo.imageset.
let args = CommandLine.arguments
let lemonURL = URL(fileURLWithPath: args[1])
let bannerURL = URL(fileURLWithPath: args[2])
let out = URL(fileURLWithPath: args[3])

func cgImage(_ url: URL) -> CGImage {
	let source = CGImageSourceCreateWithURL(url as CFURL, nil)!
	return CGImageSourceCreateImageAtIndex(source, 0, nil)!
}

let sRGB = CGColorSpace(name: CGColorSpace.sRGB)!

func context(_ width: Int, _ height: Int) -> CGContext {
	CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: sRGB, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
}

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
	CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

func save(_ image: CGImage, _ name: String) {
	let url = out.appendingPathComponent(name)
	let destination = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil)!
	CGImageDestinationAddImage(destination, image, nil)
	CGImageDestinationFinalize(destination)
	print("wrote \(name) \(image.width)x\(image.height)")
}

/// Rewrites every pixel of an image through `transform` (RGBA, 0–255, premultiplied).
func mapPixels(_ image: CGImage, _ transform: (inout UInt8, inout UInt8, inout UInt8, UInt8, Int) -> Void) -> CGImage {
	let ctx = context(image.width, image.height)
	ctx.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
	let data = ctx.data!.assumingMemoryBound(to: UInt8.self)
	let rowBytes = ctx.bytesPerRow
	for y in 0..<image.height {
		for x in 0..<image.width {
			let i = y * rowBytes + x * 4
			var r = data[i], g = data[i + 1], b = data[i + 2]
			transform(&r, &g, &b, data[i + 3], x)
			data[i] = r; data[i + 1] = g; data[i + 2] = b
		}
	}
	return ctx.makeImage()!
}

let lemon = cgImage(lemonURL)
let side = 1024
// The lemon at its native height, centred, nudged up a little as on the board.
let lemonRect = CGRect(
	x: (CGFloat(side) - CGFloat(lemon.width)) / 2,
	y: (CGFloat(side) - CGFloat(lemon.height)) / 2 + 12,
	width: CGFloat(lemon.width),
	height: CGFloat(lemon.height)
)

// Default: olive radial gradient, light from the top left.
do {
	let ctx = context(side, side)
	let gradient = CGGradient(colorsSpace: sRGB, colors: [color(0x6E8178), color(0x4D5D57), color(0x36433D)] as CFArray, locations: [0, 0.55, 1])!
	// Core Graphics' origin is the bottom left: 30% across, 20% down is y = 80%.
	let center = CGPoint(x: CGFloat(side) * 0.3, y: CGFloat(side) * 0.8)
	ctx.drawRadialGradient(gradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: CGFloat(side) * 1.1, options: [.drawsAfterEndLocation])
	ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 40, color: color(0x1A1F1C, 0.35))
	ctx.draw(lemon, in: lemonRect)
	save(ctx.makeImage()!, "AppIcon.png")
}

/// On the night ground the dark green leaf disappears, so dark variants paint
/// it sage (#6E8178). Only pixels left of `xLimit` are touched.
func withSageLeaf(_ image: CGImage, before xLimit: Int = .max) -> CGImage {
	mapPixels(image) { r, g, b, a, x in
		guard a > 0, x < xLimit, Int(r) <= Int(b) + 60 else { return }
		r = UInt8(0x6E * Int(a) / 255); g = UInt8(0x81 * Int(a) / 255); b = UInt8(0x78 * Int(a) / 255)
	}
}

// Dark: the night ground, the same lemon with a sage leaf.
do {
	let ctx = context(side, side)
	let gradient = CGGradient(colorsSpace: sRGB, colors: [color(0x1E1C19), color(0x0E0D0B)] as CFArray, locations: [0, 1])!
	ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: CGFloat(side)), end: CGPoint(x: 0, y: 0), options: [])
	ctx.draw(withSageLeaf(lemon), in: lemonRect)
	save(ctx.makeImage()!, "AppIcon-Dark.png")
}

// Tinted: grayscale on black, which iOS colours with the wallpaper's tint.
// The yellow fruit turns white and the green leaf mid grey.
do {
	let gray = mapPixels(lemon) { r, g, b, a, _ in
		guard a > 0 else { return }
		let isFruit = Int(r) > Int(b) + 60
		let level = UInt8(Double(a) * (isFruit ? 1.0 : 0.5))
		r = level; g = level; b = level
	}
	let ctx = context(side, side)
	ctx.setFillColor(color(0x000000))
	ctx.fill(CGRect(x: 0, y: 0, width: side, height: side))
	ctx.draw(gray, in: lemonRect)
	save(ctx.makeImage()!, "AppIcon-Tinted.png")
}

// Launch logo: the banner at 600 px wide, shown at 3x as 200 points.
let banner = cgImage(bannerURL)
let launchWidth = 600
let launchHeight = Int((Double(banner.height) / Double(banner.width) * Double(launchWidth)).rounded())

func launchLogo(_ image: CGImage) -> CGImage {
	let ctx = context(launchWidth, launchHeight)
	ctx.interpolationQuality = .high
	ctx.draw(image, in: CGRect(x: 0, y: 0, width: launchWidth, height: launchHeight))
	return ctx.makeImage()!
}

// The banner is a JPEG on white: white becomes transparent so the logo sits
// on the launch ground.
let bannerOnClear = mapPixels(banner) { r, g, b, _, _ in }
let transparentBanner: CGImage = {
	let ctx = context(banner.width, banner.height)
	ctx.draw(bannerOnClear, in: CGRect(x: 0, y: 0, width: banner.width, height: banner.height))
	let data = ctx.data!.assumingMemoryBound(to: UInt8.self)
	let rowBytes = ctx.bytesPerRow
	for y in 0..<banner.height {
		for x in 0..<banner.width {
			let i = y * rowBytes + x * 4
			// Alpha from how far the pixel is from white, tripled so solid
			// colours stay solid and only the anti-aliased edges fade; then the
			// white is taken out of those edges.
			let minChannel = min(data[i], data[i + 1], data[i + 2])
			let alpha = min(255, (255 - Int(minChannel)) * 3)
			guard alpha < 255 else { continue }
			if alpha <= 6 {
				data[i] = 0; data[i + 1] = 0; data[i + 2] = 0; data[i + 3] = 0
				continue
			}
			for c in 0..<3 {
				// colour = a·fg + (1−a)·white, so premultiplied fg = colour − (255 − a)
				data[i + c] = UInt8(max(0, Int(data[i + c]) - (255 - alpha)))
			}
			data[i + 3] = UInt8(alpha)
		}
	}
	return ctx.makeImage()!
}()
save(launchLogo(transparentBanner), "LaunchLogo.png")

// Dark launch logo: the dark green wordmark turns cream; the lemon on the
// left keeps its colours.
let lemonEdge = Int(Double(banner.width) * 0.19)
let creamWordmark = mapPixels(transparentBanner) { r, g, b, a, x in
	guard a > 0, x > lemonEdge else { return }
	// Cream #F4EEE5, premultiplied by the pixel's alpha.
	r = UInt8(0xF4 * Int(a) / 255); g = UInt8(0xEE * Int(a) / 255); b = UInt8(0xE5 * Int(a) / 255)
}
save(launchLogo(withSageLeaf(creamWordmark, before: lemonEdge)), "LaunchLogo-Dark.png")
