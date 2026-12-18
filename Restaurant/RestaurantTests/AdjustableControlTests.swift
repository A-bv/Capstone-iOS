import Testing
import UIKit
@testable import Restaurant

/// The rating and the quantity as VoiceOver uses them.
@MainActor
struct AdjustableControlTests {
	private func element(_ control: AdjustableControl) -> AdjustableElement {
		let element = AdjustableElement()
		element.control = control
		element.number = control.number
		return element
	}

	@Test func swipingChangesTheRatingOnlyAfterADoubleTap() {
		var ratings: [Int] = []
		let element = element(.rating(0) { ratings.append($0) })

		element.accessibilityIncrement()
		#expect(element.accessibilityTraits == .button)
		#expect(ratings.isEmpty)

		_ = element.accessibilityActivate()
		#expect(element.accessibilityTraits == .adjustable)
		element.accessibilityIncrement()
		element.accessibilityDecrement()
		element.accessibilityDecrement()
		#expect(ratings == [3, 4, 3, 2], "Rating starts from the middle")

		_ = element.accessibilityActivate()
		element.accessibilityIncrement()
		#expect(element.accessibilityTraits == .button)
		#expect(element.number == 2, "A second double tap keeps the rating")
	}

	@Test func comingBackStartsFromTheRatingGiven() {
		let element = element(.rating(2) { _ in })
		_ = element.accessibilityActivate()
		#expect(element.number == 2)
	}

	@Test func theRatingStaysBetweenOneAndFive() {
		let element = element(.rating(0) { _ in })
		_ = element.accessibilityActivate()
		for _ in 0..<7 { element.accessibilityIncrement() }
		#expect(element.number == 5)
		for _ in 0..<7 { element.accessibilityDecrement() }
		#expect(element.number == 1)
	}

	@Test func theQuantityStartsWhereItIsAndStopsAtItsMinimum() {
		var quantities: [Int] = []
		let element = element(.quantity(of: "Bruschetta", 2, unitPrice: 10, minimum: 1) { quantities.append($0) })
		#expect(element.accessibilityLabel == "Bruschetta")

		_ = element.accessibilityActivate()
		#expect(quantities.isEmpty, "The double tap alone changes nothing")
		element.accessibilityIncrement()
		for _ in 0..<4 { element.accessibilityDecrement() }
		#expect(quantities == [3, 2, 1])
	}

	@Test func thePriceIsReadOnEachSwipeAndOnceConfirmed() {
		let element = element(.quantity(of: "Bruschetta", 2, unitPrice: 10, minimum: 1) { _ in })
		let confirm = String(localized: "Double-tap to confirm.")
		#expect(element.accessibilityValue == "2, \(Money.format(20))")

		_ = element.accessibilityActivate()
		element.accessibilityIncrement()
		#expect(element.accessibilityValue == "3, \(Money.format(30)). \(confirm)")

		_ = element.accessibilityActivate()
		let value = "3, \(Money.format(30))"
		#expect(element.accessibilityValue == String(localized: "You selected \(value)"))
	}

	@Test func nothingElseCanBeReachedWhileAdjusting() {
		let window = UIWindow()
		let element = element(.rating(0) { _ in })
		window.addSubview(element)

		_ = element.accessibilityActivate()
		#expect(window.accessibilityElements as? [AdjustableElement] == [element])
		_ = element.accessibilityActivate()
		#expect(window.accessibilityElements == nil)

		_ = element.accessibilityActivate()
		element.removeFromSuperview()
		#expect(window.accessibilityElements == nil, "Leaving the screen gives the rest back")
		#expect(!element.isAdjusting)
	}

	@Test func theInstructionsAreReadUntilTheFirstChange() {
		let control = AdjustableControl.rating(0) { _ in }
		let element = element(control)
		_ = element.accessibilityActivate()
		#expect(element.accessibilityValue?.contains(control.instructions) == true)
		element.accessibilityIncrement()
		#expect(element.accessibilityValue?.contains(control.instructions) == false)
	}
}
