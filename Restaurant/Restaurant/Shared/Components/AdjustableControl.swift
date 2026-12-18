import SwiftUI
import UIKit

/// What VoiceOver reads in place of a control with a number, the lemons of a
/// rating or a dish's quantity: one element, changed in two steps. A swipe
/// goes past it like any button. A double tap starts adjusting: swiping up or
/// down then changes the number, nothing else on screen can be reached, and
/// another double tap ends it.
///
/// UIKit, because the element has to turn from a button into an adjustable
/// one while VoiceOver is on it, and SwiftUI's adjustable action can't be
/// switched on and off without replacing the element.
struct AdjustableControl: UIViewRepresentable {
	let label: String
	let number: Int
	let range: ClosedRange<Int>
	/// The number adjusting starts from when there is none yet, so the first
	/// swipe changes it either way.
	var start: Int?
	/// Read before adjusting: "Double-tap to rate."
	let hint: String
	/// Read once adjusting starts: how to change the number.
	let instructions: String
	let describe: (Int) -> String
	let onChange: (Int) -> Void

	func makeUIView(context: Context) -> AdjustableElement {
		AdjustableElement()
	}

	func updateUIView(_ element: AdjustableElement, context: Context) {
		element.control = self
		element.number = number
	}
}

extension AdjustableControl {
	static func rating(_ rating: Int, onChange: @escaping (Int) -> Void) -> AdjustableControl {
		AdjustableControl(
			label: String(localized: "Rating"),
			number: rating,
			range: 1...5,
			start: rating == 0 ? 3 : nil,
			hint: String(localized: "Double-tap to rate."),
			instructions: String(localized: "Swipe up or down to change the rating."),
			describe: { $0 == 0 ? String(localized: "Not rated") : String(localized: "\($0) out of 5 lemons") },
			onChange: onChange
		)
	}

	static func quantity(of name: String, _ quantity: Int, unitPrice: Decimal, minimum: Int, onChange: @escaping (Int) -> Void) -> AdjustableControl {
		AdjustableControl(
			label: name,
			number: quantity,
			range: minimum...Int.max,
			hint: String(localized: "Double-tap to change the quantity."),
			instructions: String(localized: "Swipe up or down to change the quantity."),
			describe: { "\($0.formatted()), \(Money.format(unitPrice * Decimal($0)))" },
			onChange: onChange
		)
	}
}

final class AdjustableElement: UIView {
	var control: AdjustableControl?
	/// Kept here too: VoiceOver reads the value before SwiftUI updates it.
	var number = 0
	private(set) var isAdjusting = false
	/// Whether the instructions are still to be read: from the double tap to
	/// the first change. They are part of the value, like how to confirm,
	/// since VoiceOver doesn't always read an adjustable element's hint.
	private var readsInstructions = false
	/// Whether the choice was just confirmed: VoiceOver then says what was
	/// selected, until it moves to another element.
	private var readsSelection = false
	/// The window whose other elements are out of reach while adjusting.
	private weak var heldWindow: UIWindow?

	override init(frame: CGRect) {
		super.init(frame: frame)
		// Touches go to the control underneath.
		isUserInteractionEnabled = false
		isAccessibilityElement = true
		// Without VoiceOver there is no double tap to end it.
		NotificationCenter.default.addObserver(self, selector: #selector(endIfVoiceOverIsOff), name: UIAccessibility.voiceOverStatusDidChangeNotification, object: nil)
	}

	@available(*, unavailable)
	required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

	override var accessibilityLabel: String? {
		get { control?.label }
		set {}
	}

	override var accessibilityTraits: UIAccessibilityTraits {
		get { isAdjusting ? .adjustable : .button }
		set {}
	}

	override var accessibilityValue: String? {
		get {
			guard let control else { return nil }
			let value = control.describe(number)
			guard isAdjusting else {
				return readsSelection ? String(localized: "You selected \(value)") : value
			}
			return [
				value + ".",
				readsInstructions ? control.instructions : nil,
				String(localized: "Double-tap to confirm."),
			].compactMap { $0 }.joined(separator: " ")
		}
		set {}
	}

	override var accessibilityHint: String? {
		// Empty rather than nil, or the system adds its own instructions.
		get { isAdjusting ? "" : control?.hint }
		set {}
	}

	override func accessibilityActivate() -> Bool {
		setAdjusting(!isAdjusting)
		return true
	}

	override func accessibilityIncrement() {
		change(by: 1)
	}

	override func accessibilityDecrement() {
		change(by: -1)
	}

	override func accessibilityPerformEscape() -> Bool {
		guard isAdjusting else { return false }
		setAdjusting(false)
		return true
	}

	override func accessibilityElementDidLoseFocus() {
		super.accessibilityElementDidLoseFocus()
		guard isAdjusting || readsSelection else { return }
		// Reading the element again can take the focus off it for a moment.
		Task {
			try? await Task.sleep(for: .milliseconds(300))
			guard !accessibilityElementIsFocused() else { return }
			readsSelection = false
			// Touching another element can still reach it: come back.
			if isAdjusting { UIAccessibility.post(notification: .layoutChanged, argument: self) }
		}
	}

	override func willMove(toWindow newWindow: UIWindow?) {
		super.willMove(toWindow: newWindow)
		if newWindow == nil { stop() }
	}

	@objc private func endIfVoiceOverIsOff() {
		if !UIAccessibility.isVoiceOverRunning { stop() }
	}

	private func setAdjusting(_ isOn: Bool) {
		if isOn {
			isAdjusting = true
			readsInstructions = true
			readsSelection = false
			heldWindow = window
			window?.accessibilityElements = [self]
			if let start = control?.start { set(start) }
		} else {
			stop()
			readsSelection = true
		}
		// VoiceOver reads the element again, with what it can do now.
		UIAccessibility.post(notification: .layoutChanged, argument: self)
	}

	private func stop() {
		isAdjusting = false
		readsInstructions = false
		heldWindow?.accessibilityElements = nil
		heldWindow = nil
	}

	private func change(by step: Int) {
		guard isAdjusting, let control else { return }
		readsInstructions = false
		if control.range.contains(number + step) { set(number + step) }
	}

	private func set(_ newNumber: Int) {
		number = newNumber
		control?.onChange(newNumber)
	}
}
