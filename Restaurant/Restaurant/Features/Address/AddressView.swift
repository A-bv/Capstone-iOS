import SwiftUI

/// Where the order goes: the saved addresses as a choice, a new one typed
/// or found from the iPhone's location, and a note for the courier.
struct AddressView: View {
	enum Purpose {
		/// From the cart: the choice is confirmed with "Deliver here".
		case delivery
		/// From the profile: a tap makes the address the usual one.
		case manage
	}

	var purpose: Purpose = .delivery

	@Environment(AddressBook.self) private var book
	@Environment(\.dismiss) private var dismiss

	@State private var selection: DeliveryAddress.ID?
	@State private var isTitleInBar = false
	@State private var form: FormRequest?
	@State private var isLocating = false
	@State private var locationProblem: String?

	/// What the add-address sheet opens with.
	private struct FormRequest: Identifiable {
		let id = UUID()
		var prefilled = DeliveryAddress(label: "", street: "", details: "", city: "")
	}

	var body: some View {
		@Bindable var book = book

		ScrollView {
			VStack(alignment: .leading, spacing: Spacing.xLarge) {
				ScreenHeader(title: title, subtitle: purpose == .manage ? "The chosen one is used for your next order." : nil, isScrolledAway: $isTitleInBar)

				GroupCard {
					Button(action: useCurrentLocation) {
						HStack {
							RowLabel(title: "Use my current location", systemImage: "location.fill", tint: .terracotta, showsChevron: false)
							if isLocating {
								ProgressView().padding(.trailing, Spacing.medium)
							}
						}
					}
					.buttonStyle(.plain)
					.disabled(isLocating)
					RowDivider()
					Button { form = FormRequest() } label: {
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
									if purpose == .manage { book.select(address.id) }
								} onDelete: {
									withAnimation(.snappy) { book.remove(address.id) }
								}
							}
						}
					}
				}

				VStack(alignment: .leading, spacing: Spacing.medium) {
					SectionCaption("Instructions for the courier")
					TextField("Instructions for the courier", text: $book.courierNote, prompt: Text("Gate code, floor, where to leave it…"), axis: .vertical)
						.lineLimit(2...4)
						.font(.body17)
						.foregroundStyle(Color.ink)
						.padding(.horizontal, Spacing.large + Spacing.xSmall)
						.padding(.vertical, Spacing.medium + 2)
						.background(Color.surface, in: RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous))
						.overlay(RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous).strokeBorder(Color.hairline))
				}
			}
			.padding(.horizontal, Spacing.large)
			.padding(.bottom, Spacing.xxLarge)
		}
		.scrollDismissesKeyboard(.interactively)
		.background(GoldenHourBackground())
		.barTitle(title, isShown: isTitleInBar)
		.safeAreaInset(edge: .bottom) {
			VStack(spacing: 0) {
				if purpose == .delivery {
					Button("Deliver here") {
						if let currentSelection { book.select(currentSelection) }
						dismiss()
					}
					.buttonStyle(.primary)
					.disabled(currentSelection == nil)
					.padding(.horizontal, Spacing.large)
					.padding(.bottom, Spacing.small)
				}
			}
			.floatingBar()
			.bottomBarBackdrop()
		}
		.sheet(item: $form) { request in
			AddressForm(prefilled: request.prefilled, suggestedKind: suggestedKind) { address in
				withAnimation(.snappy) { book.add(address) }
				selection = book.selected?.id
			}
		}
		.alert("Location unavailable", isPresented: Binding(get: { locationProblem != nil }, set: { if !$0 { locationProblem = nil } })) {
			Button("OK", role: .cancel) {}
		} message: {
			Text(locationProblem ?? "")
		}
		.sensoryFeedback(.selection, trigger: selection)
	}

	private var title: LocalizedStringKey {
		purpose == .delivery ? "Delivery address" : "Delivery addresses"
	}

	/// The chosen row, or the address the book delivers to now.
	private var currentSelection: DeliveryAddress.ID? {
		selection ?? book.selected?.id
	}

	/// "Home" first, then "Work", then "Other", by what's already saved.
	private var suggestedKind: AddressForm.Kind {
		let labels = Set(book.addresses.map(\.label))
		return AddressForm.Kind.allCases.first { !labels.contains($0.title) } ?? .other
	}

	private func useCurrentLocation() {
		isLocating = true
		Task {
			defer { isLocating = false }
			do {
				let found = try await CurrentAddressFinder().currentAddress()
				form = FormRequest(prefilled: found)
			} catch CurrentAddressFinder.Failure.denied {
				locationProblem = String(localized: "Allow Little Lemon to use your location in Settings, or type the address.")
			} catch {
				locationProblem = String(localized: "Your location couldn't be found. Type the address instead.")
			}
		}
	}
}

/// A saved address with a radio mark. A long press offers to delete it.
private struct AddressRow: View {
	let address: DeliveryAddress
	let isSelected: Bool
	let onSelect: () -> Void
	let onDelete: () -> Void

	var body: some View {
		Button(action: onSelect) {
			HStack(spacing: Spacing.medium) {
				IconTile(systemName: symbol, tint: isSelected ? .brand : .sage)
				VStack(alignment: .leading, spacing: 2) {
					Text(verbatim: address.label)
						.font(.body17Semibold)
						.foregroundStyle(Color.ink)
					Text(verbatim: [address.summary, address.city].filter { !$0.isEmpty }.joined(separator: " · "))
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

	private var symbol: String {
		switch address.label {
		case AddressForm.Kind.home.title: AddressForm.Kind.home.systemImage
		case AddressForm.Kind.work.title: AddressForm.Kind.work.systemImage
		default: AddressForm.Kind.other.systemImage
		}
	}
}
