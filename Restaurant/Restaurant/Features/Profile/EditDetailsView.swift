import SwiftUI

/// The name, email and phone, editable, the delivery addresses, and the way
/// to delete the account.
struct EditDetailsView: View {
	@Environment(AppModel.self) private var app
	@Environment(AccountStore.self) private var accounts
	@Environment(AddressStore.self) private var addresses

	@State private var viewModel: EditDetailsViewModel
	@State private var isTitleInBar = false
	@State private var isConfirmingDelete = false
	@State private var isAddingAddress = false

	private enum Field { case name, email, phone }
	@FocusState private var focus: Field?

	init(account: Account?) {
		_viewModel = State(initialValue: EditDetailsViewModel(account: account))
	}

	var body: some View {
		ScrollView {
			VStack(alignment: .leading, spacing: Spacing.xLarge) {
				// One section: what follows has no title of its own, so it goes
				// with the screen's.
				VStack(alignment: .leading, spacing: Spacing.xLarge) {
					ScreenHeader(title: Route.editDetails.title, isSection: false, isScrolledAway: $isTitleInBar)
					// At the largest text sizes, the button follows the fields
					// it saves, not the rest of the page.
					fields
						.endingWithBar { saveButton.padding(.top, Spacing.xLarge) }
				}
				.voiceOverSection()
				addressesSection
					.voiceOverSection()
				deleteSection
					.voiceOverSection()
				legalLinks
			}
			.padding(.horizontal, Spacing.large)
			.padding(.bottom, Spacing.xxLarge)
		}
		.scrollDismissesKeyboard(.interactively)
		.background(GoldenHourBackground())
		.barTitle(Route.editDetails.title, isShown: isTitleInBar)
		.bottomBar {
			BottomButtons { saveButton }
		}
		.onChange(of: focus) { previous, _ in
			if previous == .name { viewModel.hasLeftName = true }
			if previous == .email { viewModel.hasLeftEmail = true }
			if previous == .phone { viewModel.hasLeftPhone = true }
		}
		.onChange(of: [viewModel.name, viewModel.email, viewModel.phone]) {
			viewModel.didEdit()
		}
		.sensoryFeedback(.success, trigger: viewModel.justSaved) { _, isSaved in isSaved }
		.sheet(isPresented: $isAddingAddress) {
			AddressForm { address in
				withAnimation(.snappy) { addresses.add(address) }
			}
		}
		.tint(Color.brandText)
		// Its button in ink, not in iOS's destructive red, too pale to read, nor
		// in the page's tint.
		.confirmationDialog("Delete your account?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
			Button("Delete account") {
				app.deleteAccount()
				VoiceOver.announce(String(localized: "Your account was deleted"), after: .seconds(1))
			}
			Button("Keep account", role: .cancel) {}
		} message: {
			Text("Your account, addresses, orders and ratings are removed from this iPhone. This can't be undone.")
		}
		.tint(Color.ink)
	}

	private var saveButton: some View {
		Button(viewModel.justSaved ? "Saved" : "Save changes") {
			focus = nil
			viewModel.save(to: accounts)
			VoiceOver.announce(String(localized: "Saved"))
		}
		.buttonStyle(.primary)
		.unavailable(!viewModel.canSave, because: viewModel.isDirty ? "Inactive until every field is valid" : "Inactive: nothing has changed")
		.floatingBar()
	}

	private var fields: some View {
		@Bindable var viewModel = viewModel

		return VStack(alignment: .leading, spacing: Spacing.large) {
			LabeledField(title: "Name", isRequired: true, error: viewModel.showsNameError ? "Enter your name." : nil, example: "Jane Doe", isEmpty: viewModel.name.isEmpty) {
				TextField("Name", text: $viewModel.name, prompt: Text(verbatim: ""))
					.textContentType(.name)
					.submitLabel(.next)
					.focused($focus, equals: .name)
					.onSubmit { focus = .email }
			}
			LabeledField(title: "Email", isRequired: true, help: "Kept with your account on this iPhone.", error: viewModel.showsEmailError ? "Enter an email like jane@example.com." : nil, example: "you@example.com", isEmpty: viewModel.email.isEmpty) {
				TextField("Email", text: $viewModel.email, prompt: Text(verbatim: ""))
					.textContentType(.emailAddress)
					.keyboardType(.emailAddress)
					.textInputAutocapitalization(.never)
					.autocorrectionDisabled()
					.submitLabel(.next)
					.focused($focus, equals: .email)
					.onSubmit { focus = .phone }
			}
			LabeledField(title: "Phone", help: "Optional. Your courier uses it if they need to reach you.", error: viewModel.showsPhoneError ? "Enter a phone number with 10 to 15 digits." : nil, example: "(312) 555-0142", isEmpty: viewModel.phone.isEmpty) {
				TextField("Phone", text: $viewModel.phone, prompt: Text(verbatim: ""))
					.textContentType(.telephoneNumber)
					.keyboardType(.phonePad)
					.focused($focus, equals: .phone)
			}
		}
	}

	private var addressesSection: some View {
		VStack(alignment: .leading, spacing: Spacing.medium) {
			SectionCaption("Delivery addresses")
			ForEach(addresses.addresses) { address in
				AddressRow(address: address, isSelected: address.id == addresses.selected?.id, style: .field, showsRadio: addresses.addresses.count > 1) {
					addresses.select(address.id)
				} onDelete: {
					withAnimation(.snappy) { addresses.remove(address.id) }
					VoiceOver.announce(String(localized: "Address deleted: \(address.summary)"), after: .seconds(1))
				}
			}
			// Field-high, like the addresses above, so the section reads as
			// part of the form rather than a card.
			Button { isAddingAddress = true } label: {
				Label("Add an address", systemImage: "plus")
			}
			.buttonStyle(.surface)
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
		AdaptiveRow(spacing: Spacing.xSmall, stackedSpacing: 0) { isStacked in
			legalLink("Privacy Policy", .privacy, isStacked: isStacked)
			if !isStacked { Text(verbatim: "·").accessibilityHidden(true) }
			legalLink("Terms of Sale", .terms, isStacked: isStacked)
		}
		.font(.secondaryBold)
		.foregroundStyle(Color.brandText)
		.frame(maxWidth: .infinity)
	}

	private func legalLink(_ title: LocalizedStringKey, _ page: LegalPage, isStacked: Bool) -> some View {
		NavigationLink(value: Route.legal(page)) {
			Text(title)
				.multilineTextAlignment(.center)
				.frame(maxWidth: isStacked ? .infinity : nil, minHeight: Metrics.minimumTapTarget)
				.contentShape(Rectangle())
		}
		// Two pages, two sections.
		.voiceOverSection()
	}
}
