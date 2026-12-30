import SwiftUI

/// Where the order goes: the saved addresses as a choice, and a new one.
struct AddressView: View {
	@Environment(AddressStore.self) private var book
	@Environment(\.dismiss) private var dismiss

	@State private var selection: DeliveryAddress.ID?
	@State private var isTitleInBar = false
	@State private var isAddingAddress = false

	var body: some View {
		ScrollView {
			VStack(alignment: .leading, spacing: Spacing.xLarge) {
				ScreenHeader(title: Route.address.title, isScrolledAway: $isTitleInBar)

				addButton
				savedAddresses
			}
			.padding(.horizontal, Spacing.large)
			.padding(.bottom, Spacing.xxLarge)
			.endingWithBar { deliverBar }
		}
		.scrollDismissesKeyboard(.interactively)
		.background(GoldenHourBackground())
		.barTitle(Route.address.title, isShown: isTitleInBar)
		.bottomBar { deliverBar }
		.sheet(isPresented: $isAddingAddress) {
			AddressForm { address in
				withAnimation(.snappy) { book.add(address) }
				selection = book.selected?.id
			}
		}
		.sensoryFeedback(.selection, trigger: selection)
	}

	private var addButton: some View {
		GroupCard {
			Button { isAddingAddress = true } label: {
				RowLabel(title: "Add an address", systemImage: "plus", tint: .brand.opacity(0.12), symbolColor: .brandText, showsChevron: false)
			}
			.buttonStyle(.plain)
		}
		.voiceOverSection()
	}

	@ViewBuilder
	private var savedAddresses: some View {
		if !book.addresses.isEmpty {
			VStack(alignment: .leading, spacing: Spacing.medium) {
				SectionCaption("Saved addresses")
				GroupCard {
					ForEach(Array(book.addresses.enumerated()), id: \.element.id) { index, address in
						if index > 0 { RowDivider() }
						AddressRow(address: address, isSelected: address.id == currentSelection) {
							selection = address.id
						} onDelete: {
							delete(address)
						}
					}
				}
			}
			.voiceOverSection()
		}
	}

	private func delete(_ address: DeliveryAddress) {
		withAnimation(.snappy) { book.remove(address.id) }
		// Otherwise a deleted address would stay the chosen one.
		if selection == address.id { selection = nil }
		VoiceOver.announce(String(localized: "Address deleted: \(address.summary)"), after: .seconds(1))
	}

	private var deliverBar: some View {
		BottomButtons {
			Button("Deliver here") {
				if let currentSelection { book.select(currentSelection) }
				dismiss()
			}
			.buttonStyle(.primary)
			.unavailable(currentSelection == nil, because: "Inactive until you choose an address")
			.floatingBar()
		}
	}

	/// The chosen row, or the address the book delivers to now.
	private var currentSelection: DeliveryAddress.ID? {
		selection ?? book.selected?.id
	}
}

/// A saved address with a radio mark. A long press offers to delete it.
/// In a form it takes the look of the fields around it: an opaque surface
/// with a hairline and no icon tile, and no radio mark when it's the only one.
struct AddressRow: View {
	enum Style { case card, field }

	let address: DeliveryAddress
	let isSelected: Bool
	var style: Style = .card
	var showsRadio = true
	let onSelect: () -> Void
	let onDelete: () -> Void

	@State private var isConfirmingDelete = false

	var body: some View {
		Button(action: onSelect) {
			HStack(spacing: Spacing.medium) {
				if style == .card {
					IconTile(systemName: "mappin", tint: isSelected ? .brand : .sage)
				}
				VStack(alignment: .leading, spacing: 2) {
					Text(verbatim: address.summary)
						.font(.body17Semibold)
						.foregroundStyle(Color.ink)
					Text(verbatim: [address.locality, address.instructions].filter { !$0.isEmpty }.joined(separator: " · "))
						.font(.secondary)
						.foregroundStyle(Color.inkSecondary)
				}
				.frame(maxWidth: .infinity, alignment: .leading)
				if showsRadio {
					RadioMark(isOn: isSelected)
				}
			}
			.modifier(RowFrame(style: style, isSelected: isSelected && showsRadio))
			.contentShape(Rectangle())
		}
		.buttonStyle(.plain)
		// Two buttons for VoiceOver: an action would be read after the row.
		// Side by side over the row, where the keyboard's highlight shows.
		.accessibilityRepresentation {
			HStack(spacing: 0) {
				Button(action: onSelect) {
					Text(verbatim: [address.summary, address.locality, address.instructions].filter { !$0.isEmpty }.joined(separator: ", "))
				}
				.frame(maxWidth: .infinity, maxHeight: .infinity)
				.accessibilityInputLabels([Text(verbatim: address.summary)])
				.accessibilityAddTraits(isSelected && showsRadio ? .isSelected : [])
				Button("Delete \(address.summary)") { isConfirmingDelete = true }
					.frame(width: Metrics.minimumTapTarget)
					.frame(maxHeight: .infinity)
			}
		}
		// No destructive role here or below: iOS's red is too pale to read.
		.contextMenu {
			Button("Delete", systemImage: "trash", action: onDelete)
		}
		// That button deletes in one tap, where a long press shows a menu first.
		.confirmationDialog("Delete this address?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
			Button("Delete", action: onDelete)
			Button("Cancel", role: .cancel) {}
		} message: {
			Text(verbatim: address.summary)
		}
		.tint(Color.ink)
	}
}

/// A card row's padding, or a field's surface: rounded like the capsule
/// fields at their height, with the brand ink around the chosen one.
private struct RowFrame: ViewModifier {
	let style: AddressRow.Style
	let isSelected: Bool

	func body(content: Content) -> some View {
		switch style {
		case .card:
			content.padding(Spacing.medium)
		case .field:
			let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)
			content
				.padding(.horizontal, Spacing.large + Spacing.xSmall)
				.padding(.vertical, Spacing.small)
				.frame(minHeight: 52)
				.background(Color.surface, in: shape)
				.overlay(shape.strokeBorder(isSelected ? Color.brandText : Color.hairline, lineWidth: isSelected ? 1.5 : 1))
				.contentShape(shape)
		}
	}
}
