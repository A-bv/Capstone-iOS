import Testing
import UIKit
@testable import Restaurant

/// The rating and the quantity as VoiceOver uses them.
@MainActor
struct AdjustableControlTests {
	private func element(_ control: AdjustableControl) -> AdjustableElement {
		let element = AdjustableElement()
		element.control = control
		element.update(to: control.number)
		return element
	}

	/// VoiceOver goes to the next element, as a swipe to the right does; at
	/// the last one, it stays there.
	private func swipeRight(_ element: AdjustableElement) {
		swipe(element, by: 1)
	}

	private func swipeLeft(_ element: AdjustableElement) {
		swipe(element, by: -1)
	}

	private func swipe(_ element: AdjustableElement, by step: Int) {
		guard let index = element.stops.firstIndex(where: { $0 === element.current }), element.stops.indices.contains(index + step) else { return }
		element.stops[index + step].accessibilityElementDidBecomeFocused()
	}

	@Test func swipingSidewaysChangesTheRatingOnlyAfterADoubleTap() {
		var ratings: [Int] = []
		let element = element(.rating(0) { ratings.append($0) })
		#expect(element.accessibilityTraits == .button)
		#expect(element.current == nil)

		_ = element.accessibilityActivate()
		swipeRight(element)
		swipeLeft(element)
		swipeLeft(element)
		swipeRight(element)
		#expect(ratings == [5, 4, 3, 4], "Rating starts from the best")

		_ = element.current?.accessibilityActivate()
		#expect(!element.isAdjusting)
		#expect(element.number == 4, "A second double tap keeps the rating")
	}

	@Test func aVerticalSwipeIsNotTakenAsAChange() {
		let element = element(.rating(2) { _ in })
		_ = element.accessibilityActivate()
		#expect(element.current?.accessibilityTraits == .button)
	}

	@Test func comingBackStartsFromTheRatingGiven() {
		let element = element(.rating(2) { _ in })
		_ = element.accessibilityActivate()
		#expect(element.number == 2)
	}

	@Test func theRatingStaysBetweenOneAndFive() {
		let element = element(.rating(4) { _ in })
		_ = element.accessibilityActivate()
		for _ in 0..<7 { swipeRight(element) }
		#expect(element.number == 5)
		for _ in 0..<7 { swipeLeft(element) }
		#expect(element.number == 1)
	}

	@Test func theQuantityStartsWhereItIsAndStopsAtItsMinimum() {
		var quantities: [Int] = []
		let element = element(.quantity(of: "Bruschetta", 2, unitPrice: 10, minimum: 1) { quantities.append($0) })
		#expect(element.accessibilityLabel == "Bruschetta")

		_ = element.accessibilityActivate()
		#expect(quantities.isEmpty, "The double tap alone changes nothing")
		swipeRight(element)
		for _ in 0..<4 { swipeLeft(element) }
		#expect(quantities == [3, 2, 1])

		for _ in 0..<9 { swipeRight(element) }
		#expect(element.number == 10, "Every swipe finds a next number")
	}

	@Test func theButtonSaysTheQuantityBeforeAndAfter() {
		let element = element(.quantity(of: "Bruschetta", 2, unitPrice: 10, minimum: 1) { _ in })
		let adjust = String(localized: "Adjust the quantity")
		let two = "2, \(Money.format(20))"
		let three = "3, \(Money.format(30))"
		#expect(element.accessibilityValue == String(localized: "Selected quantity: \(two)") + ". \(adjust)")

		_ = element.accessibilityActivate()
		swipeRight(element)
		_ = element.current?.accessibilityActivate()
		#expect(element.accessibilityTraits == .button)
		#expect(element.accessibilityValue == String(localized: "Selected quantity: \(three)") + ". \(adjust)")
	}

	@Test func eachNumberReadsItsPriceBeforeAndOnceReached() {
		let element = element(.quantity(of: "Bruschetta", 2, unitPrice: 10, minimum: 1) { _ in })
		_ = element.accessibilityActivate()
		let stop = element.stops.first { $0.number == 3 }
		let value = "3, \(Money.format(30)). " + String(localized: "Double-tap to confirm.")
		#expect(stop?.accessibilityValue == value)
		swipeRight(element)
		#expect(element.current === stop)
		#expect(stop?.accessibilityValue == value)
	}

	@Test func takingADishOutWaitsForTheDoubleTap() {
		var quantities: [Int] = []
		let element = element(.quantity(of: "Bruschetta", 1, unitPrice: 10, minimum: 0) { quantities.append($0) })

		_ = element.accessibilityActivate()
		swipeLeft(element)
		#expect(element.number == 0)
		swipeRight(element)
		#expect(element.number == 1)
		#expect(quantities.isEmpty, "Changing one's mind leaves the dish alone")

		swipeLeft(element)
		_ = element.current?.accessibilityActivate()
		#expect(quantities == [0])
	}

	@Test func goingBackKeepsTheDishAboutToBeRemoved() {
		var quantities: [Int] = []
		let element = element(.quantity(of: "Bruschetta", 1, unitPrice: 10, minimum: 0) { quantities.append($0) })
		_ = element.accessibilityActivate()
		swipeLeft(element)
		#expect(element.current?.accessibilityPerformEscape() == true)
		#expect(quantities.isEmpty)
		#expect(element.number == 1)
		#expect(!element.isAdjusting)
	}

	@Test func nothingElseCanBeReachedWhileAdjusting() {
		let window = UIWindow()
		let element = element(.rating(0) { _ in })
		window.addSubview(element)

		_ = element.accessibilityActivate()
		#expect(window.accessibilityElements as? [AdjustingStop] == element.stops)
		#expect(element.stops.map(\.number) == [1, 2, 3, 4, 5])
		_ = element.current?.accessibilityActivate()
		#expect(window.accessibilityElements == nil)

		_ = element.accessibilityActivate()
		element.removeFromSuperview()
		#expect(window.accessibilityElements == nil, "Leaving the screen gives the rest back")
		#expect(!element.isAdjusting)
	}

	@Test func howToAdjustIsReadUntilTheFirstChange() {
		let element = element(.rating(0) { _ in })
		let instructions = String(localized: "Swipe left or right to adjust.")
		_ = element.accessibilityActivate()
		#expect(element.current?.accessibilityLabel?.hasPrefix(instructions) == true)
		swipeLeft(element)
		#expect(element.current?.accessibilityLabel?.contains(instructions) == false)
	}
}
