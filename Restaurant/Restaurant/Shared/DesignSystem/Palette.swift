import SwiftUI
import UIKit

/// The Golden Hour palette. Every color carries its light value and its Notte
/// (dark mode) value, so views never branch on the color scheme themselves.
/// Text colors clear 4.5:1 on the grounds they sit on; terracotta and sage are
/// for icon tiles only.
extension Color {
	/// Main text.
	static let ink = Color(light: 0x221F1B, dark: 0xF4EEE5)
	/// Secondary text: 6.3:1 on cream, 8.0:1 on the night ground.
	static let inkSecondary = Color(light: 0x625B53, dark: 0xB3AA9F)
	/// Small uppercase captions. A step darker than `inkSecondary`: at 12
	/// points their thin strokes render lighter than the color itself, and on
	/// the warm bottom of the page the secondary ink measured 3.9:1; this one
	/// measures 5.2:1 there.
	static let inkCaption = Color(light: 0x4F4943, dark: 0xC2B9AE)
	/// Chevrons and other marks that carry no meaning of their own.
	static let inkTertiary = Color(light: 0x8A8279, dark: 0x8C8378)

	/// The brand olive: selected states and "in your order". White text on it
	/// is 6.9:1 by day and 5.3:1 at night.
	static let brand = Color(light: 0x4D5D57, dark: 0x5E7068)
	/// The olive as text or a symbol. Olive itself measures about 2.5:1 on
	/// the night ground, so dark mode lightens it to sage.
	static let brandText = Color(light: 0x4D5D57, dark: 0xA9BDB3)
	/// The floating order and action bars.
	static let brandDeep = Color(light: 0x2E3833, dark: 0x3A342B)
	/// Lemon yellow, kept for the one primary action on a screen.
	static let lemon = Color(light: 0xF4CE14, dark: 0xF4CE14)
	/// Text and icons on lemon: 9.8:1.
	static let lemonInk = Color(light: 0x2B2716, dark: 0x2B2716)
	/// Address and payment icon tiles.
	static let terracotta = Color(light: 0xD9774F, dark: 0xD9774F)
	/// Secondary icon tiles.
	static let sage = Color(light: 0x6E8178, dark: 0x6E8178)
	/// Destructive actions such as logging out or deleting the account.
	static let destructive = Color(light: 0xB42318, dark: 0xF28B82)

	/// The page, top and bottom, under the light halos.
	static let groundTop = Color(light: 0xFCF7EF, dark: 0x18150F)
	static let groundBottom = Color(light: 0xF3EDE2, dark: 0x0F0D0A)
	/// Opaque surfaces: panels when Reduce Transparency is on, text fields.
	static let surface = Color(light: 0xFFFDF8, dark: 0x241F19)
	/// One-point separators and outlines.
	static let hairline = Color(light: 0x221F1B, lightAlpha: 0.10, lightHighAlpha: 0.55, dark: 0xFFFFFF, darkAlpha: 0.12, darkHighAlpha: 0.45)
	/// The fill of a primary button that can't be used yet.
	static let disabledFill = Color(light: 0x221F1B, lightAlpha: 0.10, dark: 0xFFFFFF, darkAlpha: 0.12)
}

extension Color {
	/// The high alphas are for Increase Contrast.
	init(light: UInt32, lightAlpha: CGFloat = 1, lightHighAlpha: CGFloat? = nil, dark: UInt32, darkAlpha: CGFloat = 1, darkHighAlpha: CGFloat? = nil) {
		self.init(uiColor: UIColor { traits in
			let isHigh = traits.accessibilityContrast == .high
			return traits.userInterfaceStyle == .dark
				? UIColor(hex: dark, alpha: isHigh ? darkHighAlpha ?? darkAlpha : darkAlpha)
				: UIColor(hex: light, alpha: isHigh ? lightHighAlpha ?? lightAlpha : lightAlpha)
		})
	}
}

private extension UIColor {
	convenience init(hex: UInt32, alpha: CGFloat) {
		self.init(
			red: CGFloat((hex >> 16) & 0xFF) / 255,
			green: CGFloat((hex >> 8) & 0xFF) / 255,
			blue: CGFloat(hex & 0xFF) / 255,
			alpha: alpha
		)
	}
}
