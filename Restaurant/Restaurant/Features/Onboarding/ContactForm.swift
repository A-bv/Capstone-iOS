import SwiftUI

/// The name and email fields with their labels and errors. Used by the
/// sign-up screen and by the sign-in sheet at payment.
struct ContactForm: View {
	@Bindable var viewModel: OnboardingViewModel

	/// Names the fields in a scroll view, so the screen can bring them back
	/// above its pinned button (see `keyboardAction`).
	static let scrollID = "ContactForm"

	private enum Field { case name, email }
	@FocusState private var focus: Field?

	var body: some View {
		VStack(alignment: .leading, spacing: Spacing.large) {
			LabeledField(title: "Name", isRequired: true, error: viewModel.showsNameError ? "Enter your name." : nil) {
				TextField("Name", text: $viewModel.name, prompt: Text(verbatim: "Jane Doe"))
					.textContentType(.name)
					.submitLabel(.next)
					.focused($focus, equals: .name)
					.onSubmit { focus = .email }
			}

			LabeledField(
				title: "Email",
				isRequired: true,
				help: "For your receipts.",
				error: viewModel.showsEmailError ? "Enter an email like jane@example.com." : nil
			) {
				// The example is verbatim: as a localized key, SwiftUI would turn
				// the email address into a blue link.
				TextField("Email", text: $viewModel.email, prompt: Text(verbatim: "you@example.com"))
					.textContentType(.emailAddress)
					.keyboardType(.emailAddress)
					.textInputAutocapitalization(.never)
					.autocorrectionDisabled()
					.submitLabel(.done)
					.focused($focus, equals: .email)
			}
		}
		.id(Self.scrollID)
		.onChange(of: focus) { previous, _ in
			if previous == .name { viewModel.hasLeftName = true }
			if previous == .email { viewModel.hasLeftEmail = true }
		}
	}
}

extension View {
	/// Pins a form's main button just above the on-screen keyboard while it
	/// is up, since the keyboard covers the button in the form. `isShown` follows the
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
/// A required field's label ends with an asterisk.
struct LabeledField<Field: View>: View {
	let title: LocalizedStringKey
	var isRequired = false
	var help: LocalizedStringKey?
	var error: LocalizedStringKey?
	@ViewBuilder var field: Field

	var body: some View {
		VStack(alignment: .leading, spacing: 6) {
			(Text(title) + Text(verbatim: isRequired ? " *" : ""))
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
				// The asterisk is in the hidden label; VoiceOver says "Required"
				// instead. A value would hide what was typed.
				.accessibilityHint(error.map { Text($0) } ?? help.map { Text($0) } ?? (isRequired ? Text("Required") : Text(verbatim: "")))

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
