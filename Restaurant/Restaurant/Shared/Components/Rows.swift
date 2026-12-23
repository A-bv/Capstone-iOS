import SwiftUI

/// A tinted circle holding one symbol, at the start of a row.
struct IconTile: View {
	let systemName: String
	var tint: Color = .brand
	var symbolColor: Color = .white

	var body: some View {
		Image(systemName: systemName)
			.font(.system(size: 17, weight: .semibold))
			.foregroundStyle(symbolColor)
			.frame(width: Metrics.iconTile, height: Metrics.iconTile)
			.background(tint.gradient, in: Circle())
			.accessibilityHidden(true)
	}
}

/// Icon tile, title, one line of help and a chevron: the content of a row
/// that opens another screen. Wrap it in a Button or a NavigationLink.
/// The arrow at the end of a row that opens another screen. It grows with
/// the text, like the system's own.
struct DisclosureChevron: View {
	var body: some View {
		Image(systemName: "chevron.right")
			.font(.system(.footnote, weight: .bold))
			.foregroundStyle(Color.inkTertiary)
			.accessibilityHidden(true)
	}
}

struct RowLabel: View {
	let title: LocalizedStringKey
	var subtitle: LocalizedStringKey?
	let systemImage: String
	var tint: Color = .brand
	var symbolColor: Color = .white
	var showsChevron = true

	var body: some View {
		HStack(spacing: Spacing.medium) {
			AdaptiveRow(stacksFrom: .accessibility4, spacing: Spacing.medium, stackedSpacing: Spacing.small) { _ in
				IconTile(systemName: systemImage, tint: tint, symbolColor: symbolColor)
				VStack(alignment: .leading, spacing: 2) {
					Text(title)
						.font(.body17Semibold)
						.foregroundStyle(Color.ink)
					if let subtitle {
						Text(subtitle)
							.font(.secondary)
							.foregroundStyle(Color.inkSecondary)
					}
				}
				.frame(maxWidth: .infinity, alignment: .leading)
			}
			if showsChevron {
				DisclosureChevron()
			}
		}
		.padding(Spacing.medium)
		.contentShape(Rectangle())
		// Voice Control takes the row's title, without the line under it.
		.accessibilityInputLabels([Text(title)])
	}
}

/// A rounded group of rows on the page, separated by hairlines that start
/// after the icon tiles: an opaque surface with a hairline, like the form
/// fields, lifted by a crisp ledge rather than a blurred shadow. A material
/// and a soft shadow were redrawn on every frame of the long order and
/// halved its scrolling frame rate on an iPhone 15 Pro (42 fps against 85).
struct GroupCard<Content: View>: View {
	@ViewBuilder var content: Content

	var body: some View {
		let shape = RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous)
		VStack(spacing: 0) {
			content
		}
		.padding(Spacing.small)
		.background(shape.liftedFill(Color.surface))
		.overlay(shape.strokeBorder(Color.hairline, lineWidth: 1))
	}
}

extension Shape {
	/// The shape filled, over two offset copies of itself in a faint shadow
	/// color: depth without a blur, so it costs nothing while scrolling.
	func liftedFill(_ fill: Color) -> some View {
		ZStack {
			self.fill(Color.black.opacity(0.03)).offset(y: 3)
			self.fill(Color.black.opacity(0.05)).offset(y: 1)
			self.fill(fill)
		}
	}
}

/// The hairline between two rows of a group, inset past the icon tile.
struct RowDivider: View {
	var body: some View {
		Rectangle()
			.fill(Color.hairline)
			.frame(height: 1)
			.padding(.leading, Metrics.iconTile + Spacing.medium * 2)
			.padding(.trailing, Spacing.medium)
			.accessibilityHidden(true)
	}
}

/// The printed-menu line: a dish name in the menu serif, a dotted leader and
/// the price. Used in the receipt.
struct MenuLine<Leading: View, Trailing: View>: View {
	let title: String
	let price: String
	var titleFont: Font = .dishName
	@ViewBuilder var leading: Leading
	@ViewBuilder var trailing: Trailing

	var body: some View {
		// The name, dots and price share a baseline; a thumbnail or button on
		// either side is centred on them, and stays its own VoiceOver element.
		HStack(spacing: Spacing.medium) {
			leading
			AdaptiveRow(alignment: .lastTextBaseline, spacing: Spacing.medium) { isStacked in
				Text(title)
					.font(titleFont)
					.foregroundStyle(Color.ink)
					.layoutPriority(1)
				if !isStacked { DottedLeader() }
				Text(price)
					.font(.body17Bold)
					.monospacedDigit()
					.foregroundStyle(Color.ink)
					.layoutPriority(1)
			}
			.frame(maxWidth: .infinity, alignment: .leading)
			.accessibilityElement(children: .combine)
			trailing
		}
	}
}

extension MenuLine where Leading == EmptyView, Trailing == EmptyView {
	init(title: String, price: String, titleFont: Font = .body17) {
		self.title = title
		self.price = price
		self.titleFont = titleFont
		self.leading = EmptyView()
		self.trailing = EmptyView()
	}
}

/// The row of dots between a name and its price on a printed menu.
struct DottedLeader: View {
	var body: some View {
		Line()
			.stroke(Color.brand.opacity(0.4), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [0.1, 5]))
			.frame(height: 2)
			.frame(minWidth: 12)
			.offset(y: -4)
			.accessibilityHidden(true)
	}

	private struct Line: Shape {
		func path(in rect: CGRect) -> Path {
			Path { path in
				path.move(to: CGPoint(x: rect.minX, y: rect.midY))
				path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
			}
		}
	}
}

#Preview {
	VStack(spacing: 24) {
		GroupCard {
			RowLabel(title: "Delivery addresses", subtitle: "Home", systemImage: "mappin", tint: .terracotta)
			RowDivider()
			RowLabel(title: "Orders", subtitle: "Track, receipts and reorder", systemImage: "receipt", tint: .sage)
		}
		MenuLine(title: "Subtotal", price: "$20.00")
	}
	.padding()
	.background(GoldenHourBackground())
}
