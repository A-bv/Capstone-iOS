import SwiftUI

/// The materials of the design system. Glass is for what floats above the
/// content (buttons, bars, the search field); the name and price over a dish
/// photo are content, so they sit on a plain material instead.
enum GlassStyle {
	/// Back, add, the course bar, the avatar.
	case control
	/// The search field and the logo capsule, which carry text.
	case strong
	/// The name and price over a photo.
	case panel
	/// The floating order and action bars.
	case pill
}

extension View {
	/// Puts the view on the given material in the given shape: Liquid Glass on
	/// iOS 26, a system material before, and an opaque surface when the user
	/// turns on Reduce Transparency.
	func glass<S: Shape>(_ style: GlassStyle, in shape: S) -> some View {
		modifier(GlassModifier(style: style, shape: shape))
	}

	/// Same as `glass(_:in:)` in a capsule, the shape of most controls.
	func glass(_ style: GlassStyle) -> some View {
		glass(style, in: Capsule())
	}
}

private struct GlassModifier<S: Shape>: ViewModifier {
	let style: GlassStyle
	let shape: S

	@Environment(\.accessibilityReduceTransparency) private var reduceTransparency

	func body(content: Content) -> some View {
		if reduceTransparency {
			content
				.background(solidFill, in: shape)
				.overlay(shape.stroke(Color.hairline, lineWidth: 1))
		} else if #available(iOS 26.0, *), style != .panel {
			content.glassEffect(liquidGlass, in: shape)
		} else {
			fallback(content)
		}
	}

	private var solidFill: Color {
		style == .pill ? .brandDeep : .surface
	}

	@available(iOS 26.0, *)
	private var liquidGlass: Glass {
		switch style {
		case .control: .regular.interactive()
		case .strong: .regular.tint(Color.groundTop.opacity(0.55))
		case .panel: .regular
		case .pill: .regular.tint(Color.brandDeep.opacity(0.9)).interactive()
		}
	}

	@ViewBuilder
	private func fallback(_ content: Content) -> some View {
		switch style {
		case .control:
			content.background(.ultraThinMaterial, in: shape)
		case .strong:
			content.background(.thinMaterial, in: shape)
		case .panel:
			content.background(.regularMaterial, in: shape)
		case .pill:
			content.background(Color.brandDeep.opacity(0.92), in: shape)
		}
	}
}

extension View {
	/// The soft, warm shadow under cards and floating bars.
	func cardShadow() -> some View {
		shadow(color: Color.black.opacity(0.08), radius: 2, y: 1)
			.shadow(color: Color(red: 0.27, green: 0.18, blue: 0.08).opacity(0.22), radius: 18, y: 12)
	}
}
