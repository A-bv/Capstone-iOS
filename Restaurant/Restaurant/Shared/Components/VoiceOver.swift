import SwiftUI

extension View {
	/// A section of the screen for VoiceOver: its Containers rotor goes from
	/// one to the next, and a sideways swipe goes through what's inside. Keep
	/// sections side by side: the rotor skips a section in another. Only while
	/// VoiceOver is on: iOS keeps the keyboard out of a section's text fields.
	func voiceOverSection(_ isSection: Bool = true) -> some View {
		modifier(VoiceOverSection(isSection: isSection))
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

private struct VoiceOverSection: ViewModifier {
	let isSection: Bool
	@Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn

	func body(content: Content) -> some View {
		if isVoiceOverOn && isSection {
			content.accessibilityElement(children: .contain)
		} else {
			content
		}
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

extension View {
	/// The title of a screen that opens: VoiceOver starts on it, so it says
	/// where it is. It would otherwise start on the back button. A tab's first
	/// screen isn't new each time: `Router.goToTitle` takes VoiceOver there.
	func screenTitle(isPushed: Bool = true) -> some View {
		modifier(ScreenTitle(isPushed: isPushed))
	}
}

private struct ScreenTitle: ViewModifier {
	let isPushed: Bool

	@AccessibilityFocusState private var isFocused: Bool
	@State private var hasAppeared = false
	@State private var isOnScreen = false
	/// None in a preview.
	@Environment(Router.self) private var router: Router?

	func body(content: Content) -> some View {
		content
			.accessibilityFocused($isFocused)
			.onAppear { isOnScreen = true }
			.onDisappear { isOnScreen = false }
			// From the tab bar, to the top of the page.
			.onChange(of: router?.titleRequests) {
				guard isOnScreen else { return }
				Task {
					// VoiceOver doesn't go to a title that is scrolled away.
					VoiceOver.scrollPageToTop()
					isFocused = false
					try? await Task.sleep(for: .milliseconds(100))
					isFocused = true
				}
			}
			.task {
				guard isPushed, !hasAppeared else { return }
				hasAppeared = true
				// Once the screen has slid in: VoiceOver can't go to it before.
				try? await Task.sleep(for: .milliseconds(700))
				guard !Task.isCancelled else { return }
				isFocused = true
			}
	}
}

enum VoiceOver {
	/// Scrolls the page on screen to its top, at once.
	@MainActor static func scrollPageToTop() {
		let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
		scenes.compactMap(\.keyWindow).forEach(scrollPageToTop(in:))
	}

	@MainActor static func scrollPageToTop(in view: UIView) {
		if let page = view as? UIScrollView, page.contentSize.height > page.bounds.height {
			page.contentOffset.y = -page.adjustedContentInset.top
		}
		view.subviews.forEach(scrollPageToTop(in:))
	}

	/// Says what just changed when nothing under the person's finger shows
	/// it. After a moment, so a screen that opens or closes at the same time
	/// doesn't talk over it. `waitsForSpeech` is for news that comes by itself:
	/// it lets VoiceOver finish what it's reading.
	@MainActor static func announce(_ text: String, after delay: Duration = .milliseconds(500), waitsForSpeech: Bool = false) {
		guard UIAccessibility.isVoiceOverRunning else { return }
		Task { @MainActor in
			try? await Task.sleep(for: delay)
			var announcement = AttributedString(text)
			announcement.accessibilitySpeechAnnouncementPriority = waitsForSpeech ? .low : .high
			AccessibilityNotification.Announcement(announcement).post()
		}
	}
}
