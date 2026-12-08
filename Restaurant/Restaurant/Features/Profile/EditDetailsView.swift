import SwiftUI

/// The name, email and phone, editable, the delivery addresses, and the way
/// to delete the account. Opens as a sheet, like the new address form:
/// Cancel leaves without saving, and saving closes it.
struct EditDetailsView: View {
	@Environment(AppModel.self) private var app
	@Environment(AccountStore.self) private var accounts
	@Environment(AddressBook.self) private var addresses
	@Environment(\.dismiss) private var dismiss

	@State private var viewModel: EditDetailsViewModel
	@State private var isConfirmingDelete = false
	@State private var isAddingAddress = false

	private enum Field { case name, email, phone }
	@FocusState private var focus: Field?

	init(account: Account?) {
		_viewModel = State(initialValue: EditDetailsViewModel(account: account))
	}

	var body: some View {
		NavigationStack {
			ScrollView {
				VStack(alignment: .leading, spacing: Spacing.xLarge) {
					Text("Personal details")
						.font(.sectionTitle)
						.foregroundStyle(Color.ink)
						.accessibilityAddTraits(.isHeader)
					fields
					Button("Save changes", action: save)
						.buttonStyle(.primary)
						.disabled(!viewModel.canSave)
					addressesSection
					deleteSection
					legalLinks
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
		.onChange(of: focus) { previous, _ in
			if previous == .email { viewModel.hasLeftEmail = true }
			if previous == .phone { viewModel.hasLeftPhone = true }
		}
		.sheet(isPresented: $isAddingAddress) {
			AddressForm { address in
				withAnimation(.snappy) { addresses.add(address) }
			}
		}
		.confirmationDialog("Delete your account?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
			Button("Delete account", role: .destructive) {
				dismiss()
				app.deleteAccount()
			}
			Button("Keep account", role: .cancel) {}
		} message: {
			Text("Your account, addresses, orders and ratings are removed from this iPhone. This can't be undone.")
		}
	}

	private func save() {
		focus = nil
		viewModel.save(to: accounts)
		dismiss()
	}

	private var fields: some View {
		@Bindable var viewModel = viewModel

		return VStack(alignment: .leading, spacing: Spacing.large) {
			LabeledField(title: "Name", isRequired: true, error: viewModel.showsNameError ? "Enter your name." : nil) {
				TextField("Name", text: $viewModel.name, prompt: Text(verbatim: "Jane Doe"))
					.textContentType(.name)
					.submitLabel(.next)
					.focused($focus, equals: .name)
					.onSubmit { focus = .email }
			}
			LabeledField(title: "Email", isRequired: true, help: "Kept with your account on this iPhone.", error: viewModel.showsEmailError ? "Enter an email like jane@example.com." : nil) {
				TextField("Email", text: $viewModel.email, prompt: Text(verbatim: "you@example.com"))
					.textContentType(.emailAddress)
					.keyboardType(.emailAddress)
					.textInputAutocapitalization(.never)
					.autocorrectionDisabled()
					.submitLabel(.next)
					.focused($focus, equals: .email)
					.onSubmit { focus = .phone }
			}
			LabeledField(title: "Phone", help: "Optional. Your courier uses it if they need to reach you.", error: viewModel.showsPhoneError ? "Enter a phone number with at least 10 digits." : nil) {
				TextField("Phone", text: $viewModel.phone, prompt: Text(verbatim: "(312) 555-0142"))
					.textContentType(.telephoneNumber)
					.keyboardType(.phonePad)
					.focused($focus, equals: .phone)
			}
		}
	}

	private var addressesSection: some View {
		VStack(alignment: .leading, spacing: Spacing.medium) {
			SectionCaption("Delivery addresses")
			GroupCard {
				ForEach(addresses.addresses) { address in
					AddressRow(address: address, isSelected: address.id == addresses.selected?.id) {
						addresses.select(address.id)
					} onDelete: {
						withAnimation(.snappy) { addresses.remove(address.id) }
					}
					RowDivider()
				}
				Button { isAddingAddress = true } label: {
					RowLabel(title: "Add an address", systemImage: "plus", tint: .brand.opacity(0.12), symbolColor: .brandText, showsChevron: false)
				}
				.buttonStyle(.plain)
			}
			if addresses.addresses.count > 1 {
				Text("The chosen one is used for your next order.")
					.font(.secondary)
					.foregroundStyle(Color.inkSecondary)
					.padding(.horizontal, Spacing.xSmall)
			}
		}
	}

	@ViewBuilder
	private var deleteSection: some View {
		if accounts.isSignedIn {
			VStack(alignment: .leading, spacing: Spacing.small) {
				Button("Delete account", role: .destructive) { isConfirmingDelete = true }
					.buttonStyle(.destructiveSurface)
				Text("Removes your account, addresses and order history. This can't be undone.")
					.font(.secondary)
					.foregroundStyle(Color.inkSecondary)
					.fixedSize(horizontal: false, vertical: true)
					.padding(.horizontal, Spacing.xSmall)
			}
			.padding(.top, Spacing.large)
		}
	}

	private var legalLinks: some View {
		HStack(spacing: Spacing.xSmall) {
			NavigationLink("Privacy Policy") { LegalView(page: .privacy) }
			Text(verbatim: "·").accessibilityHidden(true)
			NavigationLink("Terms of Sale") { LegalView(page: .terms) }
		}
		.font(.secondaryBold)
		.foregroundStyle(Color.brandText)
		.frame(maxWidth: .infinity)
	}
}
