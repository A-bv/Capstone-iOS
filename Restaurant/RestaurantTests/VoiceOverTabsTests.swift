import Testing
import UIKit
@testable import Restaurant

/// The tab bar as VoiceOver reads it.
@MainActor
struct VoiceOverTabsTests {
	private let router = Router()

	private struct Bar {
		let view: VoiceOverTabs
		/// The first tab, as found from the page.
		let entrance: NSObject
		let tabs: [NSObject]
	}

	private func bar() -> Bar {
		let view = VoiceOverTabs(router: router, order: OrderStore())
		let elements = view.accessibilityElements as? [NSObject] ?? []
		return Bar(view: view, entrance: elements[0], tabs: Array(elements.dropFirst()))
	}

	@Test func eachTabSaysThePageOnScreenThenItself() {
		let bar = bar()
		router.tab = .profile
		router.push(.paymentMethods)
		let page = String(localized: "You are on the page \(String(localized: "Payment methods")).")
		#expect(bar.tabs.count == 3)
		for tab in bar.tabs { #expect(tab.accessibilityLabel?.hasPrefix(page) == true) }
		let place = String(localized: "Tab \(2) of \(3)")
		#expect(bar.tabs[1].accessibilityLabel == "\(page) \(place), \(String(localized: "Order")), \(String(localized: "not selected"))")
	}

	@Test func aDoubleTapOpensTheTabAndTheCurrentOneItsFirstPage() {
		let bar = bar()
		router.push(.about)
		_ = bar.tabs[0].accessibilityActivate()
		#expect(router.path.isEmpty)
		#expect(router.titleRequests == 1)
		_ = bar.tabs[1].accessibilityActivate()
		#expect(router.tab == .order)
	}

	@Test func swipingUpFromAnyTabGoesToTheTopOfThePage() {
		let bar = bar()
		for (index, tab) in bar.tabs.enumerated() {
			tab.accessibilityElementDidBecomeFocused()
			tab.accessibilityElementDidLoseFocus()
			bar.entrance.accessibilityElementDidBecomeFocused()
			#expect(router.titleRequests == index + 1)
		}
	}

	@Test func theFirstTabIsFoundOnce() {
		let bar = bar()
		// From the page: the entrance reads as the first tab, which is hidden.
		bar.entrance.accessibilityElementDidBecomeFocused()
		#expect(router.titleRequests == 0)
		#expect(bar.entrance.accessibilityLabel == bar.tabs[0].accessibilityLabel)
		#expect(!bar.tabs[0].isAccessibilityElement)
		// Among the tabs: the first tab is there to go back to.
		bar.tabs[1].accessibilityElementDidBecomeFocused()
		#expect(bar.tabs[0].isAccessibilityElement)
		#expect(bar.entrance.accessibilityLabel == " ")
	}
}
