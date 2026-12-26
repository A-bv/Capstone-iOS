import SwiftUI

extension View {
	/// The text shown in an empty field. Drawn apart rather than given as the
	/// field's prompt: VoiceOver reads a prompt as if it had been typed.
	func fieldPlaceholder(_ text: LocalizedStringKey, isShown: Bool) -> some View {
		fieldPlaceholder(Text(text), isShown: isShown)
	}

	func fieldPlaceholder(verbatim text: String, isShown: Bool) -> some View {
		fieldPlaceholder(Text(verbatim: text), isShown: isShown)
	}

	private func fieldPlaceholder(_ text: Text, isShown: Bool) -> some View {
		ZStack(alignment: .topLeading) {
			if isShown {
				text
					.foregroundStyle(Color.inkSecondary)
					.allowsHitTesting(false)
					.accessibilityHidden(true)
			}
			self
		}
	}

	/// A field's opaque surface and outline. A tap anywhere on it starts
	/// typing: a text field alone only answers on its line of text.
	func fieldSurface(_ shape: some InsettableShape, stroke: Color = .hairline, onTap: @escaping () -> Void) -> some View {
		background {
			shape
				.fill(Color.surface)
				.onTapGesture(perform: onTap)
				.accessibilityHidden(true)
		}
		.overlay(shape.strokeBorder(stroke, lineWidth: 1).allowsHitTesting(false))
	}

	/// Lets a keyboard's Tab key leave a field of several lines, where it
	/// would otherwise only add a tab to the text.
	func leftWithTab(_ text: Binding<String>, focus: FocusState<Bool>.Binding) -> some View {
		onChange(of: text.wrappedValue) { _, newValue in
			guard newValue.contains("\t") else { return }
			text.wrappedValue = newValue.replacing("\t", with: "")
			focus.wrappedValue = false
		}
	}
}
