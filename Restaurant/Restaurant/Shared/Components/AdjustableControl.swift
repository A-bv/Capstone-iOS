import SwiftUI
import UIKit

/// What VoiceOver reads in place of a control with a number, the lemons of a
/// rating or a dish's quantity: one button, changed in two steps. A swipe goes
/// past it like any button. A double tap starts adjusting: swiping left or
/// right then changes the number, nothing else on screen can be reached, and
/// another double tap confirms and goes back to the button. Only put on screen
/// while VoiceOver is on: Voice Control, Switch Control and the keyboard use
/// the buttons underneath.
///
/// UIKit, because while adjusting VoiceOver has to see other elements than the
/// ones on screen, which SwiftUI can't do.
struct AdjustableControl: UIViewRepresentable {
	/// What the button reads for a number: its name, then its value, which
	/// ends with what the button does.
	struct Summary {
		let label: String
		let value: String
	}

	/// The dish, or the rating: named once it's removed.
	let name: String
	let number: Int
	let range: ClosedRange<Int>
	/// The number adjusting starts from when there is none yet, so the first
	/// swipe changes it either way.
	var start: Int?
	/// What the number is, read before it while adjusting: "Quantity".
	let unit: String
	/// Zero takes the dish out of the order, so it waits for the double tap
	/// that confirms it: the control would be gone before the person heard it.
	var removesAtZero = false
	let describe: (Int) -> String
	let summary: (Int) -> Summary
	let onChange: (Int) -> Void

	func makeUIView(context: Context) -> AdjustableElement {
		AdjustableElement()
	}

	func updateUIView(_ element: AdjustableElement, context: Context) {
		element.control = self
		element.update(to: number)
	}
}

extension AdjustableControl {
	static func rating(_ rating: Int, onChange: @escaping (Int) -> Void) -> AdjustableControl {
		let describe: (Int) -> String = {
			$0 == 0 ? String(localized: "Not rated") : String(localized: "\($0) out of 5 lemons")
		}
		return AdjustableControl(
			name: String(localized: "Rating"),
			number: rating,
			range: 1...5,
			start: rating == 0 ? 3 : nil,
			unit: String(localized: "Rating"),
			describe: describe,
			summary: {
				Summary(
					label: $0 == 0 ? String(localized: "Rating") : String(localized: "Selected rating"),
					value: describe($0) + ". " + String(localized: "Adjust the rating")
				)
			},
			onChange: onChange
		)
	}

	static func quantity(of name: String, _ quantity: Int, unitPrice: Decimal, minimum: Int, onChange: @escaping (Int) -> Void) -> AdjustableControl {
		let describe: (Int) -> String = {
			$0 == 0 ? String(localized: "Remove from the order") : "\($0.formatted()), \(Money.format(unitPrice * Decimal($0)))"
		}
		return AdjustableControl(
			name: name,
			number: quantity,
			// VoiceOver is given every number at once, so there is a last one.
			range: minimum...max(99, quantity),
			unit: String(localized: "Quantity"),
			removesAtZero: minimum == 0,
			describe: describe,
			summary: {
				Summary(
					label: name,
					value: String(localized: "Selected quantity: \(describe($0))") + ". " + String(localized: "Adjust the quantity")
				)
			},
			onChange: onChange
		)
	}
}

/// The button, and what happens while adjusting.
final class AdjustableElement: UIView {
	var control: AdjustableControl?
	/// Kept here too: VoiceOver reads the value before SwiftUI updates it.
	private(set) var number = 0
	/// The number the app has, which a removal not yet confirmed differs from.
	private var committed = 0
	private(set) var isAdjusting = false
	/// Whether how to adjust is still to be read: from the double tap to the
	/// first change.
	fileprivate private(set) var readsInstructions = false
	/// The window whose other elements are out of reach while adjusting.
	private weak var heldWindow: UIWindow?

	/// Every number, in order, all VoiceOver can reach while adjusting: a
	/// swipe goes to the one before or after. All there from the start, as
	/// VoiceOver doesn't notice one added next to the one it's on.
	private(set) var stops: [AdjustingStop] = []

	/// The one with the number chosen so far.
	var current: AdjustingStop? { stops.first { $0.number == number } }

	override init(frame: CGRect) {
		super.init(frame: frame)
		// Touches go to the control underneath.
		isUserInteractionEnabled = false
		isAccessibilityElement = true
		accessibilityTraits = .button
	}

	@available(*, unavailable)
	required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

	override var accessibilityLabel: String? {
		get { control?.summary(number).label }
		set {}
	}

	override var accessibilityValue: String? {
		get { control?.summary(number).value }
		set {}
	}

	override func accessibilityActivate() -> Bool {
		if isAdjusting { confirm() } else { startAdjusting() }
		return true
	}

	override func willMove(toWindow newWindow: UIWindow?) {
		super.willMove(toWindow: newWindow)
		if newWindow == nil { stop() }
	}

	// MARK: - Adjusting

	private func startAdjusting() {
		isAdjusting = true
		readsInstructions = true
		heldWindow = window
		if let start = control?.start { set(start) }
		stops = (control?.range).map { range in
			range.map { AdjustingStop(number: $0, owner: self, container: window ?? self) }
		} ?? []
		window?.accessibilityElements = stops
		UIAccessibility.post(notification: .layoutChanged, argument: current)
	}

	func confirm() {
		guard isAdjusting, let control else { return }
		let isRemoving = isRemoving
		stop()
		if isRemoving {
			control.onChange(0)
			VoiceOver.announce(String(localized: "Removed: \(control.name)"))
		} else {
			// The whole screen can be reached again, starting from the button.
			UIAccessibility.post(notification: .screenChanged, argument: self)
		}
	}

	/// Going back isn't confirming: a dish about to be removed stays.
	func cancel() {
		if isRemoving { number = committed }
		confirm()
	}

	private func stop() {
		isAdjusting = false
		readsInstructions = false
		heldWindow?.accessibilityElements = nil
		heldWindow = nil
		stops = []
		number = committed
	}

	fileprivate func didFocus(_ stop: AdjustingStop) {
		guard isAdjusting, stop.number != number else { return }
		readsInstructions = false
		set(stop.number)
	}

	/// Touching elsewhere can still take VoiceOver away: it comes back.
	fileprivate func didLoseFocus() {
		Task {
			// Going from one number to the next leaves both for a moment.
			try? await Task.sleep(for: .milliseconds(500))
			guard isAdjusting, !stops.contains(where: { $0.accessibilityElementIsFocused() }) else { return }
			UIAccessibility.post(notification: .layoutChanged, argument: current)
		}
	}

	private func set(_ newNumber: Int) {
		number = newNumber
		guard !isRemoving, newNumber != committed else { return }
		committed = newNumber
		control?.onChange(newNumber)
	}

	/// At zero, waiting for the double tap that takes the dish out.
	private var isRemoving: Bool {
		isAdjusting && number == 0 && control?.removesAtZero == true
	}

	func update(to newNumber: Int) {
		committed = newNumber
		if !isRemoving { number = newNumber }
	}
}

/// One number while adjusting. Going to it chooses it.
final class AdjustingStop: UIAccessibilityElement {
	let number: Int
	private weak var owner: AdjustableElement?

	init(number: Int, owner: AdjustableElement, container: Any) {
		self.number = number
		self.owner = owner
		super.init(accessibilityContainer: container)
		// Not adjustable: VoiceOver would take a vertical swipe as a change,
		// where everywhere else in the app it goes from section to section.
		accessibilityTraits = .button
	}

	override var accessibilityLabel: String? {
		get {
			guard let owner, let control = owner.control else { return nil }
			guard owner.readsInstructions, number == owner.number else { return control.unit }
			return String(localized: "Swipe left or right to adjust.") + " " + control.unit
		}
		set {}
	}

	override var accessibilityValue: String? {
		get {
			guard let control = owner?.control else { return nil }
			return control.describe(number) + ". " + String(localized: "Double-tap to confirm.")
		}
		set {}
	}

	/// The control's place on screen. The numbers before and after only take
	/// its ends, so a finger in the middle of the control doesn't change it.
	override var accessibilityFrame: CGRect {
		get {
			guard let owner else { return .zero }
			let frame = UIAccessibility.convertToScreenCoordinates(owner.bounds, in: owner)
			let end = min(24, frame.width / 4)
			return switch number {
			case ..<owner.number: CGRect(x: frame.minX, y: frame.minY, width: end, height: frame.height)
			case (owner.number + 1)...: CGRect(x: frame.maxX - end, y: frame.minY, width: end, height: frame.height)
			default: frame
			}
		}
		set {}
	}

	override func accessibilityElementDidBecomeFocused() {
		super.accessibilityElementDidBecomeFocused()
		owner?.didFocus(self)
	}

	override func accessibilityElementDidLoseFocus() {
		super.accessibilityElementDidLoseFocus()
		owner?.didLoseFocus()
	}

	override func accessibilityActivate() -> Bool {
		owner?.confirm()
		return true
	}

	override func accessibilityPerformEscape() -> Bool {
		owner?.cancel()
		return true
	}
}
