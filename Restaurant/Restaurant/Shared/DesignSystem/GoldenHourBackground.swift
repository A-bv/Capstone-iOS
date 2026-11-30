import SwiftUI

/// The page behind every screen: a warm ground lit like a terrace at the end
/// of the day, lemon light from the top corner, terracotta and sage further
/// down. At night (Notte) the same halos glow like candles. With Reduce
/// Transparency on, the halos go and only the ground stays.
struct GoldenHourBackground: View {
	@Environment(\.colorScheme) private var colorScheme
	@Environment(\.accessibilityReduceTransparency) private var reduceTransparency

	var body: some View {
		ZStack {
			LinearGradient(colors: [.groundTop, .groundBottom], startPoint: .top, endPoint: .bottom)

			if !reduceTransparency {
				halo(Color.lemon, strength: isNight ? 0.14 : 0.30, at: UnitPoint(x: 1, y: 0), radius: 440)
				halo(Color.terracotta, strength: isNight ? 0.13 : 0.22, at: UnitPoint(x: 0, y: 0.55), radius: 380)
				halo(Color.sage, strength: isNight ? 0.12 : 0.24, at: UnitPoint(x: 1, y: 1), radius: 440)
			}
		}
		.ignoresSafeArea()
		.accessibilityHidden(true)
	}

	private var isNight: Bool { colorScheme == .dark }

	private func halo(_ color: Color, strength: Double, at center: UnitPoint, radius: CGFloat) -> some View {
		RadialGradient(colors: [color.opacity(strength), color.opacity(0)], center: center, startRadius: 0, endRadius: radius)
	}
}

#Preview {
	GoldenHourBackground()
}
