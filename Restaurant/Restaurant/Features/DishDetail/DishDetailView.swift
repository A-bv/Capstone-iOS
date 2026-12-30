import SwiftUI

/// One dish, full screen over the tabs: the photo, the name and price, a
/// line that makes you want it, calories, diet, allergens and what goes in
/// it, the sauces and extras to tick, then something to know about it. The
/// photo moves slower than the panel that rises over it, and the Add bar
/// floats at the bottom.
struct DishDetailView: View {
	let dish: MenuDish

	@Environment(\.dismiss) private var dismiss
	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	@Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn

	@Environment(\.verticalSizeClass) private var verticalSizeClass
	@State private var topInset: CGFloat = 0
	@State private var viewportHeight: CGFloat = 800
	@State private var photoMinY: CGFloat = 0
	@State private var extras: [DishExtra] = []

	private var facts: DishFacts? { DishFacts.for(feedTitle: dish.id) }
	private var options: [DishExtra] { DishExtra.options(forCategory: dish.category) }

	/// A good part of the screen, so the meal shows: the details start in
	/// view, and the last of them may take a short scroll. On an iPhone on its
	/// side, a strip of it: the dish's name has to show too.
	private var photoHeight: CGFloat {
		verticalSizeClass == .compact ? 90 : min(380, max(200, viewportHeight * 0.4))
	}

	var body: some View {
		ScrollView {
			VStack(spacing: 0) {
				photo
				details
					.padding(.top, -CornerRadius.sheet)
			}
			.endingWithBar { addBar }
		}
		.background(Color.groundTop)
		.overlay(alignment: .top) { statusBarShade }
		.onGeometryChange(for: CGSize.self) { proxy in
			CGSize(width: proxy.safeAreaInsets.top, height: proxy.size.height)
		} action: { newValue in
			topInset = newValue.width
			viewportHeight = newValue.height
		}
		// VoiceOver's two-finger scrub closes the page, like a pushed screen.
		.accessibilityAction(.escape) { dismiss() }
		.navigationBarTitleDisplayMode(.inline)
		.toolbarBackground(.hidden, for: .navigationBar)
		// Light status bar over the photo, the usual one once the sheet is up.
		.toolbarColorScheme(isPhotoUnderBar ? .dark : nil, for: .navigationBar)
		.modifier(TopEdgeEffect(isHidden: isPhotoUnderBar))
		.toolbar {
			BareToolbarItem(placement: .topBarLeading) { closeButton }
			ToolbarItem(placement: .principal) { titleInBar }
		}
		.bottomBar(ground: .groundTop, spacing: 0) { addBar }
	}

	/// Shades the top of the screen while the photo is under the bar, so
	/// the status bar and back button stay readable on a light photo.
	private var statusBarShade: some View {
		LinearGradient(colors: [.black.opacity(0.42), .clear], startPoint: .top, endPoint: .bottom)
			.frame(height: topInset + 48)
			.ignoresSafeArea(edges: [.top, .horizontal])
			.opacity(isPhotoUnderBar ? 1 : 0)
			.animation(.easeOut(duration: 0.2), value: isPhotoUnderBar)
			.allowsHitTesting(false)
			.accessibilityHidden(true)
	}

	/// Left out, not faded out, while the photo shows: invisible text
	/// still counts for VoiceOver and the contrast audit.
	private var titleInBar: some View {
		ZStack {
			if !isPhotoUnderBar {
				Text(verbatim: dish.title)
					.font(.body17Bold)
					.foregroundStyle(Color.ink)
					.transition(.opacity)
			}
		}
		.animation(.easeOut(duration: 0.15), value: isPhotoUnderBar)
	}

	private var addBar: some View {
		DishAddBar(dish: dish, extras: extras, onAdded: { dismiss() })
			// Read last, as it's at the bottom: VoiceOver put it before the dish.
			.accessibilitySortPriority(-1)
	}

	/// On a disc of its own: over a light photo, the system's glass leaves a
	/// white cross too pale to see.
	private var closeButton: some View {
		Button { dismiss() } label: {
			Image(systemName: "xmark")
				.font(.system(size: 17, weight: .semibold))
				.foregroundStyle(isPhotoUnderBar ? Color.white : Color.ink)
				.frame(width: 44, height: 44)
				.background(isPhotoUnderBar ? Color.black.opacity(0.55) : Color.surface, in: Circle())
				.contentShape(Circle())
		}
		.buttonStyle(.plain)
		.accessibilityLabel("Close")
	}

	// MARK: - Photo

	private var photo: some View {
		GeometryReader { proxy in
			DishPhoto(url: dish.imageURL)
				.frame(width: proxy.size.width, height: proxy.size.height + stretch)
				.offset(y: parallaxOffset - stretch)
		}
		.frame(height: photoHeight + topInset)
		// Clipped before the negative padding, so the part under the bars
		// stays visible. The clip grows upward with the pull, so the
		// stretched photo fills the top and no band of the page shows there.
		.clipShape(GrowingTopRectangle(extraTop: stretch))
		.ignoresSafeArea(edges: .horizontal)
		.padding(.top, -topInset)
		// The name comes right after it: "Photo of Bruschetta" adds nothing.
		.accessibilityHidden(true)
		.onGeometryChange(for: CGFloat.self) { proxy in
			proxy.frame(in: .scrollView).minY
		} action: { newValue in
			photoMinY = newValue
		}
	}

	// In the scroll view's coordinates the photo's top sits at 0 at rest,
	// above 0 once scrolled, and below 0 when the screen is pulled down.

	/// How far the screen is pulled down past its top.
	private var stretch: CGFloat { max(0, photoMinY) }

	/// Scrolling up moves the photo down at 35% of the scroll speed.
	private var parallaxOffset: CGFloat {
		guard !reduceMotion else { return 0 }
		return max(0, -photoMinY) * 0.35
	}

	/// The photo is under the bar until the sheet's top reaches it.
	private var isPhotoUnderBar: Bool {
		-photoMinY < photoHeight - CornerRadius.sheet - 30
	}

	// MARK: - Details

	private var details: some View {
		// Blocks apart, their lines close, all on one left edge.
		VStack(alignment: .leading, spacing: Spacing.large + Spacing.xSmall) {
			VStack(alignment: .leading, spacing: Spacing.small) {
				DishHeader(dish: dish)
				if let facts {
					Text(verbatim: facts.tagline)
						.font(.body17)
						.foregroundStyle(Color.ink)
						.fixedSize(horizontal: false, vertical: true)
				} else if !dish.description.isEmpty {
					Text(verbatim: dish.description)
						.font(.body17)
						.foregroundStyle(Color.inkSecondary)
						.fixedSize(horizontal: false, vertical: true)
				}

				if let facts {
					DishFactsView(facts: facts)
						// The same gap as between the blocks, now that it shares their section.
						.padding(.top, Spacing.large + Spacing.xSmall - Spacing.small)

					if isVoiceOverOn {
						DishFactNote(facts: facts)
							.padding(.top, Spacing.medium)
					}
				}
			}
			.voiceOverSection()

			if !options.isEmpty {
				DishOptions(options: options, extras: $extras)
					.voiceOverSection()
			}

			// Last on screen, below what can be ordered. With VoiceOver it
			// goes with the dish instead, so it's read after the ingredients.
			if let facts, !isVoiceOverOn {
				DishFactNote(facts: facts)
			}
		}
		.padding(.horizontal, Spacing.xLarge)
		.padding(.top, Spacing.large)
		// Clear of the fade above the Add bar: the last lines stay readable.
		.padding(.bottom, Spacing.xxxLarge)
		.frame(maxWidth: .infinity, alignment: .leading)
		// Runs on past the page's end, under the Add bar, so the panel has no
		// lower edge: the bar's backdrop fades the page out instead.
		.background {
			UnevenRoundedRectangle(topLeadingRadius: CornerRadius.sheet, topTrailingRadius: CornerRadius.sheet, style: .continuous)
				.fill(Color.groundTop)
				.shadow(color: .black.opacity(0.14), radius: 20, y: -8)
				.padding(.bottom, -600)
				.ignoresSafeArea(edges: .horizontal)
		}
	}
}

/// A rectangle taller by `extraTop` above its own bounds.
private struct GrowingTopRectangle: Shape {
	var extraTop: CGFloat

	func path(in rect: CGRect) -> Path {
		Path(CGRect(x: rect.minX, y: rect.minY - extraTop, width: rect.width, height: rect.height + extraTop))
	}
}
