import SwiftUI

/// The email and phone fields with their labels, help and errors. Used by the
/// sign-up screen and by the cart when a guest is about to pay.
struct ContactForm: View {
	@Bindable var viewModel: OnboardingViewModel

	/// Names the fields in a scroll view, so the screen can bring them back
	/// above its pinned button (see `keyboardAction`).
	static let scrollID = "ContactForm"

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
		.id(Self.scrollID)
		.onChange(of: focus) { previous, _ in
			if previous == .email { viewModel.hasLeftEmail = true }
			if previous == .phone { viewModel.hasLeftPhone = true }
		}
	}
}

extension View {
	/// Pins a form's main button just above the on-screen keyboard while it
	/// is up. The keyboard covers the button in the form, and the phone
	/// keypad has no Return key to move on with. `isShown` follows the
	/// keyboard, so the button in the form can use `hiddenWhilePinned` and
	/// there is only ever one. With a hardware keyboard nothing is covered,
	/// and nothing is pinned. The system scrolls a field clear of the
	/// keyboard but not of this button, so the fields are scrolled back
	/// above it once it's there.
	func keyboardAction(_ title: LocalizedStringKey, isShown: Binding<Bool>, isEnabled: Bool, scroll: ScrollViewProxy, action: @escaping () -> Void) -> some View {
		safeAreaInset(edge: .bottom, spacing: 0) {
			if isShown.wrappedValue {
				Button(title, action: action)
					.buttonStyle(.primary)
					.disabled(!isEnabled)
					.padding(.horizontal, Spacing.xLarge)
					.padding(.vertical, Spacing.small)
					// Opaque with no fade above it: the fields end right
					// over the button, and their help line stays readable.
					.background { Color.groundTop.ignoresSafeArea(edges: .bottom) }
			}
		}
		.onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { notification in
			guard let frame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
			// A hardware keyboard leaves at most a thin bar on screen.
			let isUp = frame.height > 120
			if isUp != isShown.wrappedValue { isShown.wrappedValue = isUp }
		}
		.onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
			if isShown.wrappedValue { isShown.wrappedValue = false }
		}
		.task(id: isShown.wrappedValue) {
			guard isShown.wrappedValue else { return }
			// After the keyboard and the button have taken their place.
			try? await Task.sleep(for: .milliseconds(350))
			guard !Task.isCancelled else { return }
			withAnimation(.snappy) { scroll.scrollTo(ContactForm.scrollID, anchor: .bottom) }
		}
	}

	/// Keeps a form's own button in the layout but out of sight and out of
	/// VoiceOver while its copy is pinned above the keyboard.
	func hiddenWhilePinned(_ isPinned: Bool) -> some View {
		opacity(isPinned ? 0 : 1)
			.accessibilityHidden(isPinned)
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
