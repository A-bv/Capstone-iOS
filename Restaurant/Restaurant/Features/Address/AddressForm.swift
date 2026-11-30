import SwiftUI

/// A new delivery address: what to call it, the street, the apartment and
/// the city. Saving needs a street and a city.
struct AddressForm: View {
	let onSave: (DeliveryAddress) -> Void

	@Environment(\.dismiss) private var dismiss
	@State private var address: DeliveryAddress
	@State private var kind: Kind

	private enum Field { case street, details, city }
	@FocusState private var focus: Field?

	/// The usual names, so most addresses are named with one tap.
	enum Kind: String, CaseIterable, Identifiable {
		case home, work, other
		var id: Self { self }

		var title: String {
			switch self {
			case .home: String(localized: "Home")
			case .work: String(localized: "Work")
			case .other: String(localized: "Other")
			}
		}

		var systemImage: String {
			switch self {
			case .home: "house.fill"
			case .work: "briefcase.fill"
			case .other: "mappin"
			}
		}
	}

	init(prefilled: DeliveryAddress = DeliveryAddress(label: "", street: "", details: "", city: ""), suggestedKind: Kind = .home, onSave: @escaping (DeliveryAddress) -> Void) {
		_address = State(initialValue: prefilled)
		_kind = State(initialValue: suggestedKind)
		self.onSave = onSave
	}

	var body: some View {
		NavigationStack {
			ScrollView {
				VStack(alignment: .leading, spacing: Spacing.xLarge) {
					Text("New address")
						.font(.sectionTitle)
						.foregroundStyle(Color.ink)
						.accessibilityAddTraits(.isHeader)

					SegmentedBar(
						options: Kind.allCases.map { .init(id: $0, title: $0.title, systemImage: $0.systemImage) },
						selection: $kind,
						accessibilityLabel: String(localized: "Name of the address")
					)

					LabeledField(title: "Street") {
						TextField("Street", text: $address.street, prompt: Text(verbatim: "742 Lemon Grove Ave"))
							.textContentType(.streetAddressLine1)
							.submitLabel(.next)
							.focused($focus, equals: .street)
							.onSubmit { focus = .details }
					}
					LabeledField(title: "Apartment, floor", help: "Optional") {
						TextField("Apartment, floor", text: $address.details, prompt: Text(verbatim: "Apt 4B"))
							.textContentType(.streetAddressLine2)
							.submitLabel(.next)
							.focused($focus, equals: .details)
							.onSubmit { focus = .city }
					}
					LabeledField(title: "City") {
						TextField("City", text: $address.city, prompt: Text(verbatim: "Chicago"))
							.textContentType(.addressCity)
							.submitLabel(.done)
							.focused($focus, equals: .city)
							.onSubmit(save)
					}

					Button("Save address", action: save)
						.buttonStyle(.primary)
						.disabled(!address.isComplete)
				}
				.padding(Spacing.xLarge)
			}
			.scrollDismissesKeyboard(.interactively)
			.background(Color.groundTop)
			.toolbar {
				ToolbarItem(placement: .cancellationAction) {
					Button("Cancel") { dismiss() }
				}
			}
		}
	}

	private func save() {
		guard address.isComplete else { return }
		var saved = address
		saved.label = kind.title
		onSave(saved)
		dismiss()
	}
}
