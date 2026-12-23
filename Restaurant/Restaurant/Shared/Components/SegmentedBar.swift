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
	/// Glass where the bar floats over the content, as on the menu. Inside a
	/// scrolling page it sits on a plain track instead: glass there is
	/// redrawn on every frame of the scroll.
	var isFloating = true

	@Namespace private var thumb
	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	@Environment(\.dynamicTypeSize) private var dynamicTypeSize
	@Environment(\.colorSchemeContrast) private var contrast
	@Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor

	var body: some View {
		// Equal widths at the usual text sizes; at accessibility sizes the bar
		// scrolls sideways, so no title is shrunk or cut.
		Group {
			if dynamicTypeSize.isAccessibilitySize {
				ScrollViewReader { proxy in
					ScrollView(.horizontal, showsIndicators: false) {
						row(equalWidths: false)
					}
					// The chosen title stays in view.
					.onAppear { proxy.scrollTo(selection, anchor: .center) }
					.onChange(of: selection) { _, id in
						withAnimation(reduceMotion ? nil : .snappy) { proxy.scrollTo(id, anchor: .center) }
					}
				}
				// Lets UI tests tell a title scrolled aside from one cut off.
				.accessibilityIdentifier("sidewaysBar")
			} else {
				row(equalWidths: true)
			}
		}
		.padding(Spacing.xSmall)
		.background {
			if !isFloating {
				Capsule().fill(Color.ink.opacity(0.06))
			}
		}
		.modifier(FloatingGlass(isOn: isFloating))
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
								.liftedFill(Color.surface)
								.overlay {
									if contrast == .increased || differentiateWithoutColor {
										Capsule().strokeBorder(Color.brandText, lineWidth: 1.5)
									}
								}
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

/// The bar's glass, only while it floats.
private struct FloatingGlass: ViewModifier {
	let isOn: Bool

	func body(content: Content) -> some View {
		if isOn {
			content.glass(.control)
		} else {
			content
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
