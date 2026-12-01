import SwiftUI

/// One dish: the photo runs under the bar and moves slower than the sheet
/// that rises over it, and the dish's name moves into the bar once the photo
/// has scrolled away. The action bar floats above the home indicator.
struct DishDetailView: View {
	let dish: MenuDish
	let pairings: [MenuDish]

	@Environment(OrderStore.self) private var order
	@Environment(\.dismiss) private var dismiss
	@Environment(\.accessibilityReduceMotion) private var reduceMotion

	@State private var quantity = 1
	@State private var topInset: CGFloat = 0
	@State private var photoMinY: CGFloat = 0
	@State private var addedCount = 0

	private let photoHeight: CGFloat = 420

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
		.onGeometryChange(for: CGFloat.self) { proxy in
			proxy.safeAreaInsets.top
		} action: { newValue in
			topInset = newValue
		}
		.navigationBarTitleDisplayMode(.inline)
		.toolbarBackground(.hidden, for: .navigationBar)
		// Light status bar over the photo, the usual one once the sheet is up.
		.toolbarColorScheme(isPhotoUnderBar ? .dark : nil, for: .navigationBar)
		.modifier(TopEdgeEffect(isHidden: isPhotoUnderBar))
		.toolbar {
			ToolbarItem(placement: .principal) {
				Text(verbatim: dish.title)
					.font(.body17Bold)
					.foregroundStyle(Color.ink)
					.opacity(titleOpacity)
					.accessibilityHidden(titleOpacity < 0.5)
			}
		}
		.safeAreaInset(edge: .bottom) {
			VStack(spacing: 0) { actionBar 			}
			.floatingBar()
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
		// stays visible.
		.clipped()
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

	/// The name fades into the bar as the sheet's top reaches it.
	private var titleOpacity: Double {
		let sheetReachesBar = photoHeight - CornerRadius.sheet
		return min(1, max(0, (-photoMinY - (sheetReachesBar - 60)) / 60))
	}

	private var isPhotoUnderBar: Bool { titleOpacity < 0.5 }

	// MARK: - Details

	private var details: some View {
		VStack(alignment: .leading, spacing: Spacing.xLarge) {
			VStack(alignment: .leading, spacing: Spacing.small) {
				if !dish.category.isEmpty {
					Text(verbatim: MenuViewModel.title(forCategory: dish.category))
						.eyebrowStyle(.brandText)
				}
				HStack(alignment: .firstTextBaseline, spacing: Spacing.large) {
					Text(verbatim: dish.title)
						.font(.display)
						.foregroundStyle(Color.ink)
						.fixedSize(horizontal: false, vertical: true)
						.accessibilityAddTraits(.isHeader)
					Spacer(minLength: 0)
					Text(dish.formattedPrice)
						.font(.sectionTitle)
						.monospacedDigit()
						.foregroundStyle(Color.brandText)
				}
				if !dish.description.isEmpty {
					Text(verbatim: dish.description)
						.font(.body17)
						.foregroundStyle(Color.inkSecondary)
						.fixedSize(horizontal: false, vertical: true)
						.padding(.top, Spacing.xSmall)
				}
			}

			if !pairings.isEmpty {
				VStack(alignment: .leading, spacing: Spacing.large) {
					Text("Pairs well with")
						.font(.sectionTitle)
						.foregroundStyle(Color.ink)
						.accessibilityAddTraits(.isHeader)
					ForEach(pairings) { pairing in
						PairingRow(dish: pairing)
					}
				}
				.padding(.top, Spacing.small)
			}
		}
		.padding(Spacing.xLarge)
		.padding(.bottom, Spacing.xxLarge)
		.frame(maxWidth: .infinity, alignment: .leading)
		.background {
			UnevenRoundedRectangle(topLeadingRadius: CornerRadius.sheet, topTrailingRadius: CornerRadius.sheet, style: .continuous)
				.fill(Color.groundTop)
				.shadow(color: .black.opacity(0.14), radius: 20, y: -8)
		}
	}

	// MARK: - Action bar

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
				Text(quantity == 1 ? "Add to order" : "Add \(quantity) to order")
			}
			.buttonStyle(.primary)
		}
		.padding(Spacing.small)
		.glass(.pill)
		.cardShadow()
		.padding(.horizontal, Spacing.large)
		.padding(.bottom, Spacing.small)
	}
}

/// iOS 26 fades content under the bar into the background, which washes out
/// the photo's top. It's hidden while the photo is there, and comes back
/// once the sheet's text scrolls under the bar.
private struct TopEdgeEffect: ViewModifier {
	let isHidden: Bool

	func body(content: Content) -> some View {
		if #available(iOS 26.0, *) {
			content.scrollEdgeEffectHidden(isHidden, for: .top)
		} else {
			content
		}
	}
}

/// A suggested dish, written like a line of a printed menu, with a button to
/// add it to the order or take it back out.
private struct PairingRow: View {
	let dish: MenuDish
	@Environment(OrderStore.self) private var order

	var body: some View {
		let isInOrder = order.quantity(of: dish) > 0

		MenuLine(title: dish.title, price: dish.formattedPrice) {
			DishPhoto(url: dish.imageURL)
				.frame(width: 48, height: 48)
				.clipShape(Circle())
				.overlay(Circle().strokeBorder(Color.white, lineWidth: 2))
				.accessibilityHidden(true)
		} trailing: {
			Button {
				if isInOrder { order.removeOne(dish) } else { order.add(dish) }
			} label: {
				Image(systemName: isInOrder ? "checkmark" : "plus")
					.font(.system(size: 16, weight: .bold))
					.foregroundStyle(isInOrder ? Color.white : Color.brandText)
					.frame(width: Metrics.minimumTapTarget, height: Metrics.minimumTapTarget)
					.background(isInOrder ? Color.brand : Color.surface, in: Circle())
					.overlay(Circle().strokeBorder(isInOrder ? Color.clear : Color.brand.opacity(0.35), lineWidth: 1.5))
					.contentTransition(.symbolEffect(.replace))
			}
			.buttonStyle(.plain)
			.accessibilityLabel(Text(isInOrder ? "Remove \(dish.title) from your order" : "Add \(dish.title) to your order"))
		}
		.sensoryFeedback(.selection, trigger: isInOrder)
	}
}
