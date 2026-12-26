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
	@Environment(\.dynamicTypeSize) private var dynamicTypeSize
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
		// Shades the top of the screen while the photo is under the bar, so
		// the status bar and back button stay readable on a light photo.
		.overlay(alignment: .top) {
			LinearGradient(colors: [.black.opacity(0.42), .clear], startPoint: .top, endPoint: .bottom)
				.frame(height: topInset + 48)
				.ignoresSafeArea(edges: [.top, .horizontal])
				.opacity(isPhotoUnderBar ? 1 : 0)
				.animation(.easeOut(duration: 0.2), value: isPhotoUnderBar)
				.allowsHitTesting(false)
				.accessibilityHidden(true)
		}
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
			// Left out, not faded out, while the photo shows: invisible text
			// still counts for VoiceOver and the contrast audit.
			ToolbarItem(placement: .principal) {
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
		}
		.bottomBar(ground: .groundTop, spacing: 0) { addBar }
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
				header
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
					VStack(alignment: .leading, spacing: Spacing.small) {
						factsRow(facts)
						if !facts.allergens.isEmpty {
							allergens(facts)
						}
						ingredients(facts)
					}
					// The same gap as between the blocks, now that it shares their section.
					.padding(.top, Spacing.large + Spacing.xSmall - Spacing.small)

					if isVoiceOverOn {
						didYouKnow(facts)
							.padding(.top, Spacing.medium)
					}
				}
			}
			.voiceOverSection()

			if !options.isEmpty {
				optionsSection
					.voiceOverSection()
			}

			// Last on screen, below what can be ordered. With VoiceOver it
			// goes with the dish instead, so it's read after the ingredients.
			if let facts, !isVoiceOverOn {
				didYouKnow(facts)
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

	private var header: some View {
		VStack(alignment: .leading, spacing: Spacing.small) {
			if !dish.category.isEmpty {
				Text(verbatim: MenuViewModel.title(forCategory: dish.category))
					.eyebrowStyle(.brandText)
			}
			ViewThatFits(in: .horizontal) {
				if !dynamicTypeSize.isAccessibilitySize {
					HStack(alignment: .firstTextBaseline, spacing: Spacing.large) {
						title
						Spacer(minLength: 0)
						price
					}
				}
				VStack(alignment: .leading, spacing: Spacing.xSmall) {
					title
					price
				}
			}
		}
	}

	private var title: some View {
		LargeTitle(verbatim: dish.title)
			.foregroundStyle(Color.ink)
			.accessibilityAddTraits(.isHeader)
			.screenTitle()
			// Before the course above it, so the section opens on the dish's name.
			.accessibilitySortPriority(1)
	}

	private var price: some View {
		Text(dish.formattedPrice)
			.font(.sectionTitle)
			.monospacedDigit()
			.foregroundStyle(Color.brandText)
	}

	/// Calories and diet, as small chips on one line under the name. Where
	/// they don't fit, they drop their icons, then wrap at large text sizes.
	private func factsRow(_ facts: DishFacts) -> some View {
		ViewThatFits(in: .horizontal) {
			chips(facts, icons: true, in: HStackLayout(spacing: 6))
			chips(facts, icons: false, in: HStackLayout(spacing: 6))
			chips(facts, icons: true, in: FlowLayout(spacing: 6))
		}
	}

	private func chips(_ facts: DishFacts, icons: Bool, in layout: some Layout) -> some View {
		AnyLayout(layout) {
			FactChip(systemImage: icons ? "flame" : nil, text: Text("\(facts.calories) kcal"))
			ForEach(facts.tags) { tag in
				FactChip(systemImage: icons ? tag.systemImage : nil, text: Text(verbatim: tag.title))
			}
		}
	}

	/// "Contains gluten and milk.": a line of text under the chips, found
	/// without taking over the page.
	private func allergens(_ facts: DishFacts) -> some View {
		Label {
			Text("Contains \(facts.allergens.map(\.title).formatted(.list(type: .and))).")
		} icon: {
			Image(systemName: "exclamationmark.triangle")
				.foregroundStyle(Color.terracotta)
		}
		.font(.secondary)
		.foregroundStyle(Color.inkSecondary)
		.fixedSize(horizontal: false, vertical: true)
	}

	private func didYouKnow(_ facts: DishFacts) -> some View {
		VStack(alignment: .leading, spacing: Spacing.small) {
			caption("Did you know?")
			Text(verbatim: facts.fact)
				.font(.secondary)
				.foregroundStyle(Color.inkSecondary)
				.fixedSize(horizontal: false, vertical: true)
		}
	}

	private func ingredients(_ facts: DishFacts) -> some View {
		let list = facts.ingredients.formatted(.list(type: .and))
		return Text("\(Text("Ingredients:").font(.secondaryBold).foregroundStyle(Color.ink)) \(list)")
			.font(.secondary)
			.foregroundStyle(Color.inkSecondary)
			.fixedSize(horizontal: false, vertical: true)
	}

	private var optionsSection: some View {
		VStack(alignment: .leading, spacing: Spacing.small) {
			caption("Sauces and extras")
			FlowLayout(spacing: Spacing.small) {
				ForEach(options) { extra in
					OptionChip(extra: extra, isSelected: extras.contains(extra)) {
						toggle(extra)
					}
				}
			}
		}
		.sensoryFeedback(.selection, trigger: extras)
	}

	/// A section's caption, on the page's left edge like the course above
	/// the name.
	private func caption(_ text: LocalizedStringKey) -> some View {
		Text(text)
			.eyebrowStyle()
			.fixedSize(horizontal: false, vertical: true)
			.spokenAsWritten(text)
			.accessibilityAddTraits(.isHeader)
	}

	private func toggle(_ extra: DishExtra) {
		if let index = extras.firstIndex(of: extra) {
			extras.remove(at: index)
		} else {
			extras.append(extra)
		}
	}
}

/// "320 kcal", "Vegetarian": a fact about the dish in a small capsule.
private struct FactChip: View {
	let systemImage: String?
	let text: Text

	var body: some View {
		HStack(spacing: 6) {
			if let systemImage {
				Image(systemName: systemImage)
			}
			text
		}
		.foregroundStyle(Color.brandText)
		.font(.secondaryBold)
		.lineLimit(1)
		.minimumScaleFactor(0.7)
		.padding(.horizontal, 10)
		.padding(.vertical, 6)
		.background(Color.brand.opacity(0.1), in: Capsule())
		.accessibilityElement(children: .combine)
	}
}

/// A sauce or extra, ticked on the dish's page: "Tzatziki +$1.00".
private struct OptionChip: View {
	let extra: DishExtra
	let isSelected: Bool
	let action: () -> Void

	@Environment(\.dynamicTypeSize) private var dynamicTypeSize

	var body: some View {
		// A capsule, except around the two lines of the largest text.
		let shape = RoundedRectangle(cornerRadius: dynamicTypeSize.isAccessibilitySize ? CornerRadius.tile : 100, style: .continuous)
		Button(action: action) {
			HStack(spacing: 6) {
				Image(systemName: isSelected ? "checkmark" : "plus")
					.font(.system(size: 12, weight: .bold))
				AdaptiveRow(spacing: 6) { _ in
					Text(verbatim: extra.name)
					if extra.price > 0 {
						Text(verbatim: "+" + Money.format(extra.price))
							.monospacedDigit()
							.opacity(isSelected ? 1 : 0.8)
							.fixedSize()
					}
				}
			}
			.font(.secondaryBold)
			.multilineTextAlignment(.leading)
			.foregroundStyle(isSelected ? Color.white : Color.ink)
			.padding(.horizontal, Spacing.medium)
			.padding(.vertical, 6)
			.frame(minHeight: 36)
			.background(isSelected ? Color.brand : Color.surface, in: shape)
			.overlay(shape.strokeBorder(isSelected ? Color.clear : Color.hairline, lineWidth: 1))
			// Taller to the touch than to the eye, up to the next row's.
			.padding(.vertical, 4)
			.contentShape(Rectangle())
		}
		.buttonStyle(.plain)
		.padding(.vertical, -4)
		.animation(.snappy, value: isSelected)
		.accessibilityLabel(Text(verbatim: extra.name))
		.accessibilityValue(extra.price > 0 ? Text(verbatim: "+" + Money.format(extra.price)) : Text("Free"))
		.accessibilityAddTraits(isSelected ? .isSelected : [])
	}
}

/// A rectangle taller by `extraTop` above its own bounds.
private struct GrowingTopRectangle: Shape {
	var extraTop: CGFloat

	func path(in rect: CGRect) -> Path {
		Path(CGRect(x: rect.minX, y: rect.minY - extraTop, width: rect.width, height: rect.height + extraTop))
	}
}
