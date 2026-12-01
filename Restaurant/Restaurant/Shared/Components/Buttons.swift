import SwiftUI

/// The one lemon button per screen: Add to order, View order, Pay. It fills
/// the width it's given, like the board's buttons; the caller narrows it.
/// Disabled, it turns sand with taupe text, so it still reads as a button.
struct PrimaryButtonStyle: ButtonStyle {
	@Environment(\.isEnabled) private var isEnabled

	func makeBody(configuration: Configuration) -> some View {
		configuration.label
			.font(.body17Bold)
			// The caption ink rather than the secondary one: on the sand fill
			// the secondary ink fell short of 4.5:1.
			.foregroundStyle(isEnabled ? Color.lemonInk : Color.inkCaption)
			.multilineTextAlignment(.center)
			.padding(.horizontal, Spacing.xLarge)
			.frame(maxWidth: .infinity, minHeight: 52)
			.background {
				Capsule().fill(isEnabled ? AnyShapeStyle(lemonFill) : AnyShapeStyle(Color.hairline))
			}
			.overlay {
				Capsule().strokeBorder(Color.white.opacity(isEnabled ? 0.5 : 0), lineWidth: 1).blendMode(.overlay)
			}
			.contentShape(Capsule())
			.scaleEffect(configuration.isPressed ? 0.97 : 1)
			.animation(.snappy(duration: 0.2), value: configuration.isPressed)
	}

	private var lemonFill: LinearGradient {
		LinearGradient(
			colors: [Color(red: 0.976, green: 0.863, blue: 0.271), Color(red: 0.945, green: 0.780, blue: 0.055)],
			startPoint: .top,
			endPoint: .bottom
		)
	}
}

/// A label on glass, for secondary actions such as "Get help".
struct GlassButtonStyle: ButtonStyle {
	func makeBody(configuration: Configuration) -> some View {
		configuration.label
			.font(.body17Bold)
			.foregroundStyle(Color.ink)
			.padding(.horizontal, Spacing.xLarge)
			.frame(minHeight: 52)
			.glass(.control)
			.contentShape(Capsule())
			.opacity(configuration.isPressed ? 0.7 : 1)
	}
}

/// A secondary action in the content, such as "Get help": text on an opaque
/// surface with a hairline. Opaque rather than glass, since glass is for what
/// floats above the content, and so its contrast can be measured.
struct SurfaceButtonStyle: ButtonStyle {
	var role: ButtonRole?

	func makeBody(configuration: Configuration) -> some View {
		configuration.label
			.font(.body17Bold)
			.foregroundStyle(role == .destructive ? Color.destructive : Color.ink)
			.padding(.horizontal, Spacing.xLarge)
			.frame(maxWidth: .infinity, minHeight: 52)
			.background(Color.surface, in: Capsule())
			.overlay(Capsule().strokeBorder(role == .destructive ? Color.destructive.opacity(0.3) : Color.hairline, lineWidth: 1))
			.contentShape(Capsule())
			.opacity(configuration.isPressed ? 0.7 : 1)
	}
}

/// A 48-point round glass button holding one symbol, such as back or close.
struct GlassCircleButtonStyle: ButtonStyle {
	func makeBody(configuration: Configuration) -> some View {
		configuration.label
			.font(.body17Bold)
			.foregroundStyle(Color.ink)
			.frame(width: Metrics.controlSize, height: Metrics.controlSize)
			.glass(.control, in: Circle())
			.contentShape(Circle())
			.opacity(configuration.isPressed ? 0.7 : 1)
	}
}

extension ButtonStyle where Self == PrimaryButtonStyle {
	static var primary: PrimaryButtonStyle { PrimaryButtonStyle() }
}

extension ButtonStyle where Self == GlassButtonStyle {
	static var glassLabel: GlassButtonStyle { GlassButtonStyle() }
}

extension ButtonStyle where Self == SurfaceButtonStyle {
	static var surface: SurfaceButtonStyle { SurfaceButtonStyle() }
	static var destructiveSurface: SurfaceButtonStyle { SurfaceButtonStyle(role: .destructive) }
}

extension ButtonStyle where Self == GlassCircleButtonStyle {
	static var glassCircle: GlassCircleButtonStyle { GlassCircleButtonStyle() }
}
