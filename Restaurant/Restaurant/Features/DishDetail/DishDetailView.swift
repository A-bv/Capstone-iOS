import SwiftUI

/// One dish: the photo runs under the bar and moves slower than the sheet
/// that rises over it, and the dish's name moves into the bar once the photo
/// has scrolled away. The name, price, calories, diet and description show
/// without scrolling; ingredients and allergens follow. Sauces and extras
/// are ticked in the order. The action bar floats above the home indicator
/// with the price.
struct DishDetailView: View {
	let dish: MenuDish

	@Environment(OrderStore.self) private var order
	@Environment(\.dismiss) private var dismiss
	@Environment(\.accessibilityReduceMotion) private var reduceMotion

	@State private var quantity = 1
	@State private var topInset: CGFloat = 0
	@State private var viewportHeight: CGFloat = 800
	@State private var photoMinY: CGFloat = 0
	@State private var addedCount = 0

	private var facts: DishFacts? { DishFacts.for(feedTitle: dish.id) }
	private var hasExtras: Bool { !DishExtra.options(forCategory: dish.category).isEmpty }

	/// About a third of the screen, so the name, the price, the facts and the
	/// description show without scrolling on every iPhone.
	private var photoHeight: CGFloat {
		min(340, max(240, viewportHeight * 0.33))
	}

	var body: some View {
		ScrollView {
			VStack(spacing: 0) {
				photo
				details
					.padding(.top, -CornerRadius.sheet)
			}
		}
		.background(Color.groundTop)
		// Shades the top of the screen while the photo is under the bar, so
		// the status bar and back button stay readable on a light photo.
		.overlay(alignment: .top) {
			LinearGradient(colors: [.black.opacity(0.42), .clear], startPoint: .top, endPoint: .bottom)
				.frame(height: topInset + 48)
				.ignoresSafeArea(edges: .top)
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
		.navigationBarTitleDisplayMode(.inline)
		.toolbarBackground(.hidden, for: .navigationBar)
		// Light status bar over the photo, the usual one once the sheet is up.
		.toolbarColorScheme(isPhotoUnderBar ? .dark : nil, for: .navigationBar)
		.modifier(TopEdgeEffect(isHidden: isPhotoUnderBar))
		.toolbar {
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
		.safeAreaInset(edge: .bottom, spacing: 0) {
			actionBar
				.floatingBar()
				.bottomBarBackdrop(.groundTop)
		}
		.sensoryFeedback(.success, trigger: addedCount)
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
		.padding(.top, -topInset)
		.accessibilityElement(children: .ignore)
		.accessibilityLabel(Text("Photo of \(dish.title)"))
		.accessibilityAddTraits(.isImage)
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
		VStack(alignment: .leading, spacing: Spacing.xLarge) {
			header

			if let facts {
				factsRow(facts)
			}

			if !dish.description.isEmpty {
				Text(verbatim: dish.description)
					.font(.body17)
					.foregroundStyle(Color.inkSecondary)
					.fixedSize(horizontal: false, vertical: true)
			}

			if hasExtras {
				Label("Sauces and extras are ticked in your order.", systemImage: "checkmark.circle")
					.font(.secondary)
					.foregroundStyle(Color.inkSecondary)
					.fixedSize(horizontal: false, vertical: true)
			}

			// Below the fold: what's in it, for those who look.
			if let facts {
				ingredients(facts)
			}

			if facts != nil {
				Text("Calories and allergens are example values in this demo. If you have an allergy, ask the restaurant before ordering.")
					.font(.secondary)
					.foregroundStyle(Color.inkSecondary)
					.fixedSize(horizontal: false, vertical: true)
			}
		}
		.padding(Spacing.xLarge)
		.padding(.bottom, Spacing.large)
		.frame(maxWidth: .infinity, alignment: .leading)
		.background {
			UnevenRoundedRectangle(topLeadingRadius: CornerRadius.sheet, topTrailingRadius: CornerRadius.sheet, style: .continuous)
				.fill(Color.groundTop)
				.shadow(color: .black.opacity(0.14), radius: 20, y: -8)
		}
	}

	private var header: some View {
		VStack(alignment: .leading, spacing: Spacing.small) {
			if !dish.category.isEmpty {
				Text(verbatim: MenuViewModel.title(forCategory: dish.category))
					.eyebrowStyle(.brandText)
			}
			ViewThatFits(in: .horizontal) {
				HStack(alignment: .firstTextBaseline, spacing: Spacing.large) {
					title
					Spacer(minLength: 0)
					price
				}
				VStack(alignment: .leading, spacing: Spacing.xSmall) {
					title
					price
				}
			}
		}
	}

	private var title: some View {
		Text(verbatim: dish.title)
			.font(.display)
			.limitedToFirstAccessibilitySize()
			.foregroundStyle(Color.ink)
			.fixedSize(horizontal: false, vertical: true)
			.accessibilityAddTraits(.isHeader)
	}

	private var price: some View {
		Text(dish.formattedPrice)
			.font(.sectionTitle)
			.monospacedDigit()
			.foregroundStyle(Color.brandText)
	}

	/// Calories and diet, as small chips under the name.
	private func factsRow(_ facts: DishFacts) -> some View {
		FlowLayout(spacing: Spacing.small) {
			FactChip(systemImage: "flame", text: Text("\(facts.calories) kcal"))
			ForEach(facts.tags) { tag in
				FactChip(systemImage: tag.systemImage, text: Text(verbatim: tag.title))
			}
		}
	}

	private func ingredients(_ facts: DishFacts) -> some View {
		VStack(alignment: .leading, spacing: Spacing.medium) {
			SectionCaption("Ingredients")
			Text(verbatim: Self.sentence(facts.ingredients))
				.font(.body17)
				.foregroundStyle(Color.ink)
				.fixedSize(horizontal: false, vertical: true)
				.padding(.horizontal, Spacing.xSmall)
			if !facts.allergens.isEmpty {
				Label {
					Text("Contains \(facts.allergens.map(\.title).formatted(.list(type: .and))).")
				} icon: {
					Image(systemName: "exclamationmark.triangle.fill")
						.foregroundStyle(Color.terracotta)
				}
				.font(.secondaryBold)
				.foregroundStyle(Color.ink)
				.padding(.horizontal, Spacing.xSmall)
			}
		}
	}

	/// "Romaine lettuce, tomatoes and feta": the list as a sentence.
	static func sentence(_ items: [String]) -> String {
		let list = items.formatted(.list(type: .and))
		return list.prefix(1).uppercased() + list.dropFirst()
	}

	// MARK: - Action bar

	private var total: Decimal {
		dish.priceValue * Decimal(quantity)
	}

	private var actionBar: some View {
		HStack(spacing: Spacing.small) {
			QuantityStepper(
				name: dish.title,
				quantity: quantity,
				minimum: 1,
				look: .onPill,
				onDecrement: { quantity -= 1 },
				onIncrement: { quantity += 1 }
			)
			.padding(2)

			Button {
				order.add(dish, quantity: quantity)
				addedCount += 1
				dismiss()
			} label: {
				// Short, so it stays on one line in every language: the
				// stepper already says how many. At the largest text sizes
				// it may take a second line rather than cut the price.
				Text("Add · \(Money.format(total))")
					.lineLimit(2)
					.minimumScaleFactor(0.85)
					.multilineTextAlignment(.center)
					.contentTransition(.numericText())
			}
			.buttonStyle(.primary)
			.accessibilityLabel(Text("Add to order, \(Money.format(total))"))
		}
		.padding(Spacing.small)
		.glass(.pill)
		.cardShadow()
		.padding(.horizontal, Spacing.large)
		.padding(.bottom, Spacing.small)
		.animation(.snappy, value: total)
	}
}

/// "320 kcal", "Vegetarian": a fact about the dish in a small capsule.
private struct FactChip: View {
	let systemImage: String
	let text: Text

	var body: some View {
		Label { text } icon: { Image(systemName: systemImage) }
			.font(.secondaryBold)
			.foregroundStyle(Color.brandText)
			.padding(.horizontal, Spacing.medium)
			.padding(.vertical, 6)
			.background(Color.brand.opacity(0.1), in: Capsule())
			.accessibilityElement(children: .combine)
	}
}

/// A rectangle taller by `extraTop` above its own bounds.
private struct GrowingTopRectangle: Shape {
	var extraTop: CGFloat

	func path(in rect: CGRect) -> Path {
		Path(CGRect(x: rect.minX, y: rect.minY - extraTop, width: rect.width, height: rect.height + extraTop))
	}
}
