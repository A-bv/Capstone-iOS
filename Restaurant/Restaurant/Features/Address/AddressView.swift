import SwiftUI

/// Where the order goes: the saved addresses as a choice, and a new one.
struct AddressView: View {
	@Environment(AddressBook.self) private var book
	@Environment(\.dismiss) private var dismiss

	@State private var selection: DeliveryAddress.ID?
	@State private var isTitleInBar = false
	@State private var isAddingAddress = false

	var body: some View {
		ScrollView {
			VStack(alignment: .leading, spacing: Spacing.xLarge) {
				ScreenHeader(title: "Delivery address", isScrolledAway: $isTitleInBar)

				GroupCard {
					Button { isAddingAddress = true } label: {
						RowLabel(title: "Add an address", systemImage: "plus", tint: .brand.opacity(0.12), symbolColor: .brandText, showsChevron: false)
					}
					.buttonStyle(.plain)
				}

				if !book.addresses.isEmpty {
					VStack(alignment: .leading, spacing: Spacing.medium) {
						SectionCaption("Saved addresses")
						GroupCard {
							ForEach(Array(book.addresses.enumerated()), id: \.element.id) { index, address in
								if index > 0 { RowDivider() }
								AddressRow(address: address, isSelected: address.id == currentSelection) {
									selection = address.id
								} onDelete: {
									withAnimation(.snappy) { book.remove(address.id) }
								}
							}
						}
					}
				}
			}
			.padding(.horizontal, Spacing.large)
			.padding(.bottom, Spacing.xxLarge)
		}
		.scrollDismissesKeyboard(.interactively)
		.background(GoldenHourBackground())
		.barTitle("Delivery address", isShown: isTitleInBar)
		.safeAreaInset(edge: .bottom) {
			VStack(spacing: 0) {
				Button("Deliver here") {
					if let currentSelection { book.select(currentSelection) }
					dismiss()
				}
				.buttonStyle(.primary)
				.disabled(currentSelection == nil)
				.padding(.horizontal, Spacing.large)
				.padding(.bottom, Spacing.small)
			}
			.floatingBar()
			.bottomBarBackdrop()
		}
		.sheet(isPresented: $isAddingAddress) {
			AddressForm { address in
				withAnimation(.snappy) { book.add(address) }
				selection = book.selected?.id
			}
		}
		.sensoryFeedback(.selection, trigger: selection)
	}

	/// The chosen row, or the address the book delivers to now.
	private var currentSelection: DeliveryAddress.ID? {
		selection ?? book.selected?.id
	}
}

/// A saved address with a radio mark. A long press offers to delete it.
struct AddressRow: View {
	let address: DeliveryAddress
	let isSelected: Bool
	let onSelect: () -> Void
	let onDelete: () -> Void

	var body: some View {
		Button(action: onSelect) {
			HStack(spacing: Spacing.medium) {
				IconTile(systemName: "mappin", tint: isSelected ? .brand : .sage)
				VStack(alignment: .leading, spacing: 2) {
					Text(verbatim: address.summary)
						.font(.body17Semibold)
						.foregroundStyle(Color.ink)
					Text(verbatim: [address.locality, address.instructions].filter { !$0.isEmpty }.joined(separator: " · "))
						.font(.secondary)
						.foregroundStyle(Color.inkSecondary)
				}
				.frame(maxWidth: .infinity, alignment: .leading)
				RadioMark(isOn: isSelected)
			}
			.padding(Spacing.medium)
			.contentShape(Rectangle())
		}
		.buttonStyle(.plain)
		.accessibilityElement(children: .combine)
		.accessibilityAddTraits(isSelected ? .isSelected : [])
		.accessibilityAction(named: Text("Delete"), onDelete)
		.contextMenu {
			Button("Delete", systemImage: "trash", role: .destructive, action: onDelete)
		}
	}
}
