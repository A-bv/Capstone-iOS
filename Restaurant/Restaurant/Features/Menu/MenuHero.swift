import SwiftUI

/// The top of the menu: the restaurant's own photo running under the status
/// bar, with the greeting. The photo moves at under half the scroll speed, so
/// the page feels layered, and stretches when the menu is pulled down.
struct MenuHero: View {
	/// The height of the status and navigation bars, which the photo runs under.
	let topInset: CGFloat
	let greeting: String
	/// The photo's height under the bars. The menu sizes it to the screen,
	/// so the first row of dishes ends just above the tab bar.
	let height: CGFloat
	/// Set while the photo is still under the bar, so the menu keeps a
	/// light status bar over it.
	@Binding var isUnderBar: Bool

	@State private var minY: CGFloat = 0
	@Environment(\.accessibilityReduceMotion) private var reduceMotion

	var body: some View {
		VStack(alignment: .leading, spacing: Spacing.small) {
			Spacer(minLength: topInset + 40)
			Text("Mediterranean · Chicago")
				.eyebrowStyle(.white.opacity(0.85))
			Text(verbatim: greeting)
				.font(.display)
				.foregroundStyle(.white)
				.shadow(color: .black.opacity(0.45), radius: 10)
				.fixedSize(horizontal: false, vertical: true)
				.accessibilityAddTraits(.isHeader)
			Text("Family recipes, served with a modern twist.")
				.font(.secondary)
				.foregroundStyle(.white.opacity(0.92))
				.fixedSize(horizontal: false, vertical: true)
		}
		.padding(.horizontal, Spacing.xLarge)
		.padding(.bottom, Spacing.xxLarge + Spacing.small)
		.frame(maxWidth: .infinity, minHeight: height + topInset, alignment: .bottomLeading)
		.background { photo }
		// The clip grows upward with the pull, so the stretched photo fills
		// the gap above the header and the page's ground never shows there.
		.clipShape(HeroClip(extraTop: stretch))
		.padding(.top, -topInset)
		.onGeometryChange(for: CGFloat.self) { proxy in
			proxy.frame(in: .scrollView).minY
		} action: { newValue in
			minY = newValue
			let underBar = newValue > -(height - 40)
			if underBar != isUnderBar { isUnderBar = underBar }
		}
	}

	private var photo: some View {
		GeometryReader { proxy in
			Image("MenuHeaderImage")
				.resizable()
				.scaledToFill()
				.frame(width: proxy.size.width, height: proxy.size.height + stretch)
				.offset(y: parallaxOffset - stretch)
				.overlay { HeroScrim(textStart: 0.58).offset(y: -stretch) }
		}
		.accessibilityHidden(true)
	}

	// In the scroll view's coordinates the hero's top sits at 0 at rest,
	// above 0 once scrolled, and below 0 when the menu is pulled down.

	/// How far the menu is pulled down past its top.
	private var stretch: CGFloat {
		max(0, minY)
	}

	/// Scrolling up moves the photo down at 45% of the scroll speed.
	private var parallaxOffset: CGFloat {
		guard !reduceMotion else { return 0 }
		return max(0, -minY) * 0.45
	}
}

/// The header's shape: square at the top, rounded at the bottom, and taller
/// by `extraTop` above its own bounds.
private struct HeroClip: Shape {
	var extraTop: CGFloat

	func path(in rect: CGRect) -> Path {
		var grown = rect
		grown.origin.y -= extraTop
		grown.size.height += extraTop
		return UnevenRoundedRectangle(bottomLeadingRadius: CornerRadius.sheet, bottomTrailingRadius: CornerRadius.sheet, style: .continuous).path(in: grown)
	}
}

extension MenuHero {
	/// The part of the day a greeting is for.
	enum Daypart: Equatable {
		case morning, afternoon, evening

		init(hour: Int) {
			switch hour {
			case 5..<12: self = .morning
			case 12..<17: self = .afternoon
			default: self = .evening
			}
		}

		/// In the person's own language, like the rest of the app.
		var salute: String {
			switch self {
			case .morning: String(localized: "Good morning")
			case .afternoon: String(localized: "Good afternoon")
			case .evening: String(localized: "Good evening")
			}
		}
	}

	/// "Good morning", "Good afternoon" or "Good evening", by the time of
	/// day, with the first name when the person gave one.
	static func greeting(for date: Date, firstName: String?, calendar: Calendar = .current) -> String {
		let salute = Daypart(hour: calendar.component(.hour, from: date)).salute
		guard let firstName, !firstName.isEmpty else { return salute }
		return "\(salute), \(firstName)"
	}
}
