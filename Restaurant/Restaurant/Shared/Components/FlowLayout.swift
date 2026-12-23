import SwiftUI

/// Lays views out in rows like words in a paragraph, starting a new row when
/// the next one doesn't fit. Used for chips, whose count and width vary with
/// the language and the text size.
struct FlowLayout: Layout {
	var spacing: CGFloat = Spacing.small

	func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
		let rows = rows(for: subviews, width: proposal.width ?? .infinity)
		let height = rows.map(\.height).reduce(0, +) + spacing * CGFloat(max(rows.count - 1, 0))
		let width = rows.map(\.width).max() ?? 0
		return CGSize(width: proposal.width ?? width, height: height)
	}

	func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
		var y = bounds.minY
		for row in rows(for: subviews, width: bounds.width) {
			var x = bounds.minX
			for index in row.indices {
				let size = size(of: subviews[index], within: bounds.width)
				subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
				x += size.width + spacing
			}
			y += row.height + spacing
		}
	}

	/// A chip's own size, or the row's width if it's wider: its text wraps.
	private func size(of subview: LayoutSubview, within width: CGFloat) -> CGSize {
		let ideal = subview.sizeThatFits(.unspecified)
		return ideal.width > width ? subview.sizeThatFits(ProposedViewSize(width: width, height: nil)) : ideal
	}

	private struct Row {
		var indices: [Int] = []
		var width: CGFloat = 0
		var height: CGFloat = 0
	}

	private func rows(for subviews: Subviews, width: CGFloat) -> [Row] {
		var rows: [Row] = []
		var current = Row()
		for index in subviews.indices {
			let size = size(of: subviews[index], within: width)
			let needed = current.indices.isEmpty ? size.width : current.width + spacing + size.width
			if needed > width, !current.indices.isEmpty {
				rows.append(current)
				current = Row()
			}
			current.width = current.indices.isEmpty ? size.width : current.width + spacing + size.width
			current.height = max(current.height, size.height)
			current.indices.append(index)
		}
		if !current.indices.isEmpty { rows.append(current) }
		return rows
	}
}
