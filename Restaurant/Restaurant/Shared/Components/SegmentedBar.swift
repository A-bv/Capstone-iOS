import SwiftUI

/// A glass capsule with one lifted white thumb, used for the courses on the
/// menu and for Delivery or Pickup in the order. The thumb slides between
/// options and each change taps the selection haptic.
struct SegmentedBar<ID: Hashable>: View {
	struct Option: Identifiable {
		let id: ID
		let title: String
		var systemImage: String?
	}

	let options: [Option]
	@Binding var selection: ID
	var accessibilityLabel: String

	@Namespace private var thumb
	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	@Environment(\.dynamicTypeSize) private var dynamicTypeSize

	var body: some View {
		// Equal widths at the usual text sizes; at accessibility sizes the bar
		// scrolls sideways, so no title is shrunk or cut.
		Group {
			if dynamicTypeSize.isAccessibilitySize {
				ScrollView(.horizontal, showsIndicators: false) {
					row(equalWidths: false)
				}
			} else {
				row(equalWidths: true)
			}
		}
		.padding(Spacing.xSmall)
		.glass(.control)
		.accessibilityElement(children: .contain)
		.accessibilityLabel(accessibilityLabel)
		.sensoryFeedback(.selection, trigger: selection)
	}

	private func row(equalWidths: Bool) -> some View {
		HStack(spacing: Spacing.xSmall) {
			ForEach(options) { option in
				let isSelected = option.id == selection
				Button {
					withAnimation(reduceMotion ? nil : .snappy(duration: 0.3)) {
						selection = option.id
					}
				} label: {
					HStack(spacing: 6) {
						if let symbol = option.systemImage {
							Image(systemName: symbol)
								.imageScale(.small)
						}
						Text(option.title)
					}
					.font(isSelected ? .secondaryBold : .secondaryBold.weight(.semibold))
					.foregroundStyle(Color.ink)
					.padding(.horizontal, equalWidths ? 0 : Spacing.large)
					.frame(maxWidth: equalWidths ? .infinity : nil, minHeight: Metrics.minimumTapTarget)
					.background {
						if isSelected {
							Capsule()
								.fill(Color.surface)
								.shadow(color: .black.opacity(0.12), radius: 6, y: 3)
								.matchedGeometryEffect(id: "thumb", in: thumb)
						}
					}
					.contentShape(Capsule())
				}
				.buttonStyle(.plain)
				.accessibilityAddTraits(isSelected ? [.isSelected] : [])
			}
		}
	}
}

#Preview {
	@Previewable @State var course = "starters"
	SegmentedBar(
		options: [.init(id: "starters", title: "Starters"), .init(id: "mains", title: "Mains"), .init(id: "desserts", title: "Desserts")],
		selection: $course,
		accessibilityLabel: "Courses"
	)
	.padding()
}
