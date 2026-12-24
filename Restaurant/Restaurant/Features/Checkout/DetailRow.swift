import SwiftUI

/// A row that states a fact with a caption above it: "DELIVER TO / Home /
/// 742 Lemon Grove Ave".
struct DetailRow: View {
	let caption: LocalizedStringKey
	let title: Text
	let detail: Text
	let systemImage: String
	var showsChevron = false

	var body: some View {
		HStack(spacing: Spacing.medium) {
			IconTile(systemName: systemImage)
			VStack(alignment: .leading, spacing: 2) {
				Text(caption)
					.eyebrowStyle()
				title
					.font(.body17Semibold)
					.foregroundStyle(Color.ink)
				detail
					.font(.secondary)
					.foregroundStyle(Color.inkSecondary)
			}
			.frame(maxWidth: .infinity, alignment: .leading)
			if showsChevron {
				DisclosureChevron()
			}
		}
		.padding(Spacing.medium)
		.contentShape(Rectangle())
		.accessibilityElement(children: .combine)
		.accessibilityInputLabels([title])
	}
}
