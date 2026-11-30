import SwiftUI

/// The one lemon button per screen: Add to order, View order, Pay.
/// Disabled, it turns sand with taupe text, so it still reads as a button.
struct PrimaryButtonStyle: ButtonStyle {
	@Environment(\.isEnabled) private var isEnabled

	func makeBody(configuration: Configuration) -> some View {
		configuration.label
			.font(.body17Bold)
			.foregroundStyle(isEnabled ? Color.lemonInk : Color.inkSecondary)
			.padding(.horizontal, Spacing.xLarge)
			.frame(minHeight: 52)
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

extension ButtonStyle where Self == GlassCircleButtonStyle {
	static var glassCircle: GlassCircleButtonStyle { GlassCircleButtonStyle() }
}
