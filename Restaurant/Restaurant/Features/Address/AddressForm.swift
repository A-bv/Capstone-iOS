import SwiftUI

/// A new delivery address: the number and street, the postal code and the
/// city, all required, and what the courier needs to know, such as the
/// apartment and the floor.
struct AddressForm: View {
	let onSave: (DeliveryAddress) -> Void

	@Environment(\.dismiss) private var dismiss
	@State private var address: DeliveryAddress

	private enum Field { case street, postalCode, city, instructions }
	@FocusState private var focus: Field?

	init(onSave: @escaping (DeliveryAddress) -> Void) {
		_address = State(initialValue: DeliveryAddress(street: "", details: "", city: ""))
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

					LabeledField(title: "Number and street", isRequired: true) {
						TextField("Number and street", text: $address.street, prompt: Text(verbatim: "742 Lemon Grove Ave"))
							.textContentType(.streetAddressLine1)
							.submitLabel(.next)
							.focused($focus, equals: .street)
							.onSubmit { focus = .postalCode }
					}
					LabeledField(title: "Postal code", isRequired: true) {
						// Letters and a Return key: codes aren't digits only
						// everywhere, and the field moves on with Return.
						TextField("Postal code", text: $address.postalCode, prompt: Text(verbatim: "60601"))
							.textContentType(.postalCode)
							.keyboardType(.numbersAndPunctuation)
							.textInputAutocapitalization(.characters)
							.autocorrectionDisabled()
							.submitLabel(.next)
							.focused($focus, equals: .postalCode)
							.onSubmit { focus = .city }
					}
					LabeledField(title: "City", isRequired: true) {
						TextField("City", text: $address.city, prompt: Text(verbatim: "Chicago"))
							.textContentType(.addressCity)
							.submitLabel(.next)
							.focused($focus, equals: .city)
							.onSubmit { focus = .instructions }
					}
					LabeledField(title: "Instructions for the courier", help: "Optional") {
						TextField("Instructions for the courier", text: $address.instructions, prompt: Text("Apartment, floor, gate code…"), axis: .vertical)
							.lineLimit(1...4)
							.focused($focus, equals: .instructions)
					}

					Button("Save address", action: save)
						.buttonStyle(.primary)
						.disabled(!canSave)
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

	private var canSave: Bool {
		address.isComplete && !address.postalCode.trimmingCharacters(in: .whitespaces).isEmpty
	}

	private func save() {
		guard canSave else { return }
		onSave(address)
		dismiss()
	}
}
