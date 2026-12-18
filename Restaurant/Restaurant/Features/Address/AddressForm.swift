import SwiftUI

/// A new delivery address: the number and street, the ZIP code and the city,
/// all required and checked by `AddressValidator`, and what the courier needs
/// to know, such as the apartment and the floor. A field shows its error once
/// the user has left it.
struct AddressForm: View {
	let onSave: (DeliveryAddress) -> Void

	@Environment(\.dismiss) private var dismiss
	@State private var address: DeliveryAddress

	private enum Field { case street, postalCode, city, instructions }
	@FocusState private var focus: Field?
	@State private var leftFields: Set<Field> = []
	@State private var contentHeight: CGFloat = 0
	@State private var isKeyboardUp = false

	init(onSave: @escaping (DeliveryAddress) -> Void) {
		_address = State(initialValue: DeliveryAddress(street: "", details: "", city: ""))
		self.onSave = onSave
	}

	var body: some View {
		NavigationStack {
			ScrollViewReader { proxy in
				ScrollView {
					VStack(alignment: .leading, spacing: Spacing.large) {
						Text("New address")
							.font(.sectionTitle)
							.foregroundStyle(Color.ink)
							.accessibilityAddTraits(.isHeader)

						LabeledField(title: "Number and street", isRequired: true, error: showsError(.street, AddressValidator.isValidStreet(address.street)) ? "Enter a number and a street, like 742 Lemon Grove Ave." : nil) {
							TextField("Number and street", text: $address.street, prompt: Text(verbatim: "742 Lemon Grove Ave"))
								.textContentType(.streetAddressLine1)
								.submitLabel(.next)
								.focused($focus, equals: .street)
								.onSubmit { focus = .postalCode }
						}
						.id(Field.street)
						LabeledField(title: "Postal code", isRequired: true, error: showsError(.postalCode, AddressValidator.isValidPostalCode(address.postalCode)) ? "Enter a 5-digit ZIP code, like 60601." : nil) {
							// Digits with a Return key, so the field moves on, and
							// the dash of a ZIP+4 code.
							TextField("Postal code", text: $address.postalCode, prompt: Text(verbatim: "60601"))
								.textContentType(.postalCode)
								.keyboardType(.numbersAndPunctuation)
								.autocorrectionDisabled()
								.submitLabel(.next)
								.focused($focus, equals: .postalCode)
								.onSubmit { focus = .city }
						}
						.id(Field.postalCode)
						LabeledField(title: "City", isRequired: true, error: showsError(.city, AddressValidator.isValidCity(address.city)) ? "Enter a city name, like Chicago." : nil) {
							TextField("City", text: $address.city, prompt: Text(verbatim: "Chicago"))
								.textContentType(.addressCity)
								.submitLabel(.next)
								.focused($focus, equals: .city)
								.onSubmit { focus = .instructions }
						}
						.id(Field.city)
						LabeledField(title: "Instructions for the courier") {
							TextField("Instructions for the courier", text: $address.instructions, prompt: Text("Apartment, floor, gate code…"))
								.submitLabel(.done)
								.focused($focus, equals: .instructions)
								.onSubmit(save)
								.onChange(of: address.instructions) { _, text in
									if text.count > AddressValidator.instructionsLimit {
										address.instructions = String(text.prefix(AddressValidator.instructionsLimit))
									}
								}
						}
						.id(Field.instructions)

						Button("Save address", action: save)
							.buttonStyle(.primary)
							.disabled(!canSave)
							.hiddenWhilePinned(isKeyboardUp)
					}
					.padding(Spacing.xLarge)
					.measuredHeight($contentHeight)
				}
				.scrollDismissesKeyboard(.interactively)
				.keyboardAction("Save address", isShown: $isKeyboardUp, isEnabled: canSave, scroll: proxy, to: focus.map(AnyHashable.init), action: save)
			}
			.background(Color.groundTop)
			.onChange(of: focus) { previous, _ in
				if let previous { leftFields.insert(previous) }
			}
			.toolbar {
				ToolbarItem(placement: .cancellationAction) {
					Button("Cancel") { dismiss() }
				}
			}
		}
		.fittedSheet(to: contentHeight)
	}

	private var canSave: Bool {
		AddressValidator.isValid(address)
	}

	/// Whether a field the user has left holds something that isn't valid.
	private func showsError(_ field: Field, _ isValid: Bool) -> Bool {
		leftFields.contains(field) && !isValid
	}

	private func save() {
		guard canSave else { return }
		onSave(address)
		dismiss()
	}
}
