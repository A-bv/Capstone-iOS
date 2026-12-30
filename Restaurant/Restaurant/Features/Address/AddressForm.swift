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
	/// Whether the instructions were cut at their limit.
	@State private var areInstructionsCut = false

	init(onSave: @escaping (DeliveryAddress) -> Void) {
		_address = State(initialValue: DeliveryAddress(street: "", city: ""))
		self.onSave = onSave
	}

	var body: some View {
		NavigationStack {
			ScrollViewReader { proxy in
				ScrollView {
					VStack(alignment: .leading, spacing: Spacing.large) {
						// The title and its fields, one VoiceOver section.
						VStack(alignment: .leading, spacing: Spacing.large) {
							Text("New address")
								.font(.sectionTitle)
								.foregroundStyle(Color.ink)
								.accessibilityAddTraits(.isHeader)
								.screenTitle()
							streetField
							postalCodeField
							cityField
							instructionsField
						}
						.voiceOverSection()

						saveButton
					}
					.padding(Spacing.xLarge)
					.measuredHeight($contentHeight)
				}
				.scrollDismissesKeyboard(.interactively)
				.keyboardAction("Save address", isShown: $isKeyboardUp, isEnabled: canSave, because: "Inactive until every field is valid", scroll: proxy, to: focus.map(AnyHashable.init), action: save)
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
		// Typed text isn't lost to a stray swipe; Cancel still closes the form.
		.interactiveDismissDisabled(![address.street, address.postalCode, address.city, address.instructions].allSatisfy(\.isEmpty))
	}

	// MARK: - Parts

	private var streetField: some View {
		LabeledField(title: "Number and street", isRequired: true, error: showsError(.street, AddressValidator.isValidStreet(address.street)) ? "Enter a number and a street, like 742 Lemon Grove Ave." : nil, example: "742 Lemon Grove Ave", isEmpty: address.street.isEmpty) {
			TextField("Number and street", text: $address.street, prompt: Text(verbatim: ""))
				.textContentType(.streetAddressLine1)
				.submitLabel(.next)
				.focused($focus, equals: .street)
				.onSubmit { focus = .postalCode }
		}
		.id(Field.street)
	}

	private var postalCodeField: some View {
		LabeledField(title: "Postal code", isRequired: true, error: showsError(.postalCode, AddressValidator.isValidPostalCode(address.postalCode)) ? "Enter a 5-digit ZIP code, like 60601." : nil, example: "60601", isEmpty: address.postalCode.isEmpty) {
			// Digits with a Return key, so the field moves on, and
			// the dash of a ZIP+4 code.
			TextField("Postal code", text: $address.postalCode, prompt: Text(verbatim: ""))
				.textContentType(.postalCode)
				.keyboardType(.numbersAndPunctuation)
				.autocorrectionDisabled()
				.submitLabel(.next)
				.focused($focus, equals: .postalCode)
				.onSubmit { focus = .city }
		}
		.id(Field.postalCode)
	}

	private var cityField: some View {
		LabeledField(title: "City", isRequired: true, error: showsError(.city, AddressValidator.isValidCity(address.city)) ? "Enter a city name, like Chicago." : nil, example: "Chicago", isEmpty: address.city.isEmpty) {
			TextField("City", text: $address.city, prompt: Text(verbatim: ""))
				.textContentType(.addressCity)
				.submitLabel(.next)
				.focused($focus, equals: .city)
				.onSubmit { focus = .instructions }
		}
		.id(Field.city)
	}

	private var instructionsField: some View {
		LabeledField(title: "Instructions for the courier", help: areInstructionsCut ? "Instructions are limited to 200 characters." : nil) {
			TextField("Instructions for the courier", text: $address.instructions, prompt: Text("Apartment, floor, gate code…").foregroundStyle(Color.inkSecondary))
				.submitLabel(.done)
				.focused($focus, equals: .instructions)
				.onSubmit(save)
				.onChange(of: address.instructions) { _, text in limitInstructions(text) }
		}
		.id(Field.instructions)
	}

	private var saveButton: some View {
		Button("Save address", action: save)
			.buttonStyle(.primary)
			.unavailable(!canSave, because: "Inactive until every field is valid")
			.voiceOverSection()
			.hiddenWhilePinned(isKeyboardUp)
	}

	// MARK: - Logic

	private var canSave: Bool {
		AddressValidator.isValid(address)
	}

	/// Whether a field the user has left holds something that isn't valid.
	private func showsError(_ field: Field, _ isValid: Bool) -> Bool {
		leftFields.contains(field) && !isValid
	}

	/// Cuts the instructions at their limit, and says so.
	private func limitInstructions(_ text: String) {
		if text.count > AddressValidator.instructionsLimit {
			address.instructions = String(text.prefix(AddressValidator.instructionsLimit))
			areInstructionsCut = true
			VoiceOver.announce(String(localized: "Instructions are limited to 200 characters."))
		}
	}

	private func save() {
		guard canSave else { return }
		onSave(address)
		dismiss()
		VoiceOver.announce(String(localized: "Address saved: \(address.summary)"), after: .seconds(1))
	}
}
