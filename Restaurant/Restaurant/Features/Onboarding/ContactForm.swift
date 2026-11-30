import SwiftUI

/// The email and phone fields with their labels, help and errors. Used by the
/// sign-up screen and by the cart when a guest is about to pay.
struct ContactForm: View {
	@Bindable var viewModel: OnboardingViewModel
	var onSubmit: () -> Void

	private enum Field { case email, phone }
	@FocusState private var focus: Field?

	var body: some View {
		VStack(alignment: .leading, spacing: Spacing.large) {
			LabeledField(title: "Email", error: viewModel.showsEmailError ? "Enter an email like jane@example.com." : nil) {
				// The example is verbatim: as a localized key, SwiftUI would turn
				// the email address into a blue link.
				TextField("Email", text: $viewModel.email, prompt: Text(verbatim: "you@example.com"))
					.textContentType(.emailAddress)
					.keyboardType(.emailAddress)
					.textInputAutocapitalization(.never)
					.autocorrectionDisabled()
					.submitLabel(.next)
					.focused($focus, equals: .email)
					.onSubmit { focus = .phone }
			}

			LabeledField(
				title: "Phone",
				help: "Your courier uses it if they need to reach you.",
				error: viewModel.showsPhoneError ? "Enter a phone number with at least 10 digits." : nil
			) {
				TextField("Phone", text: $viewModel.phone, prompt: Text(verbatim: "(312) 555-0142"))
					.textContentType(.telephoneNumber)
					.keyboardType(.phonePad)
					.focused($focus, equals: .phone)
			}
		}
		.onChange(of: focus) { previous, _ in
			if previous == .email { viewModel.hasLeftEmail = true }
			if previous == .phone { viewModel.hasLeftPhone = true }
		}
		.toolbar {
			ToolbarItemGroup(placement: .keyboard) {
				Spacer()
				Button("Done") {
					focus = nil
					onSubmit()
				}
			}
		}
	}
}

/// A label above a capsule field, with an optional line of help or an error.
struct LabeledField<Field: View>: View {
	let title: LocalizedStringKey
	var help: LocalizedStringKey?
	var error: LocalizedStringKey?
	@ViewBuilder var field: Field

	var body: some View {
		VStack(alignment: .leading, spacing: 6) {
			Text(title)
				.eyebrowStyle()
				.padding(.horizontal, Spacing.xSmall)
				.accessibilityHidden(true)

			field
				.font(.body17)
				.foregroundStyle(Color.ink)
				.padding(.horizontal, Spacing.large + Spacing.xSmall)
				.frame(minHeight: 52)
				.background(Color.surface, in: Capsule())
				.overlay(Capsule().strokeBorder(error == nil ? Color.hairline : Color.destructive, lineWidth: 1))
				.accessibilityLabel(Text(title))
				.accessibilityHint(error.map { Text($0) } ?? help.map { Text($0) } ?? Text(verbatim: ""))

			if let error {
				Label(error, systemImage: "exclamationmark.circle.fill")
					.font(.secondary)
					.foregroundStyle(Color.destructive)
					.padding(.horizontal, Spacing.xSmall)
					.accessibilityHidden(true)
			} else if let help {
				Text(help)
					.font(.secondary)
					.foregroundStyle(Color.inkSecondary)
					.padding(.horizontal, Spacing.xSmall)
					.fixedSize(horizontal: false, vertical: true)
			}
		}
	}
}
