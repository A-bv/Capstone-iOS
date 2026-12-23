import SwiftUI

extension View {
	/// A section of the screen for VoiceOver: its Containers rotor goes from
	/// one to the next, and a sideways swipe goes through what's inside. Keep
	/// sections side by side: the rotor skips a section in another.
	func voiceOverSection() -> some View {
		accessibilityElement(children: .contain)
	}

	/// A button that can't be used yet. VoiceOver reads why right after its
	/// name; iOS still adds "dimmed", which Switch and Voice Control rely on.
	func unavailable(_ isUnavailable: Bool, because reason: LocalizedStringKey) -> some View {
		disabled(isUnavailable)
			.accessibilityValue(isUnavailable ? Text(reason) : Text(verbatim: ""))
	}

	/// For a caption drawn in capitals: VoiceOver can spell a word it's given
	/// in capitals, so it gets the text as written.
	func spokenAsWritten(_ text: LocalizedStringKey) -> some View {
		accessibilityElement(children: .ignore)
			.accessibilityLabel(Text(text))
			// Still text: without the trait, it reads as a control.
			.accessibilityAddTraits(.isStaticText)
	}
}

extension View {
	/// While VoiceOver is on, something else is read in place of this view;
	/// Voice Control, Switch Control and the keyboard keep the view itself.
	func replacedForVoiceOver(@ViewBuilder by replacement: () -> some View = { EmptyView() }) -> some View {
		modifier(VoiceOverReplacement(replacement: replacement()))
	}
}

private struct VoiceOverReplacement<Replacement: View>: ViewModifier {
	let replacement: Replacement

	@Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn

	func body(content: Content) -> some View {
		// Two branches rather than `accessibilityHidden(isVoiceOverOn)`: with
		// false, it brings back the parts of the view hidden on their own.
		if isVoiceOverOn {
			content
				.accessibilityHidden(true)
				.overlay { replacement }
		} else {
			content
		}
	}
}

enum VoiceOver {
	/// Says what just changed when nothing under the person's finger shows
	/// it. After a moment, so a screen that opens or closes at the same time
	/// doesn't talk over it.
	@MainActor static func announce(_ text: String, after delay: Duration = .milliseconds(500)) {
		guard UIAccessibility.isVoiceOverRunning else { return }
		Task { @MainActor in
			try? await Task.sleep(for: delay)
			var announcement = AttributedString(text)
			announcement.accessibilitySpeechAnnouncementPriority = .high
			AccessibilityNotification.Announcement(announcement).post()
		}
	}
}
