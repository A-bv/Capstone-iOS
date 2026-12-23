import SwiftUI
import UIKit

/// The tab bar as VoiceOver reads it, laid over the system's while VoiceOver
/// is on. Each tab says which page is on screen before its own name. The bar is
/// one section: swiping left or right goes from tab to tab, swiping up from any
/// of them goes to the top of the page, where the system would first stop on
/// the first tab, and a double tap opens the tab at its top.
struct VoiceOverTabBar: UIViewRepresentable {
	let router: Router
	let order: OrderStore

	func makeUIView(context: Context) -> TabBarReplacer {
		TabBarReplacer(tabs: VoiceOverTabs(router: router, order: order))
	}

	func updateUIView(_ replacer: TabBarReplacer, context: Context) {}
}

/// Puts the tabs over the system's bar while it's in the window itself: next
/// to that bar, as VoiceOver doesn't find them in a SwiftUI overlay.
final class TabBarReplacer: UIView {
	private let tabs: VoiceOverTabs
	private weak var systemBar: UITabBar?

	init(tabs: VoiceOverTabs) {
		self.tabs = tabs
		super.init(frame: .zero)
		isUserInteractionEnabled = false
	}

	@available(*, unavailable)
	required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

	override func didMoveToWindow() {
		super.didMoveToWindow()
		systemBar?.accessibilityElementsHidden = false
		systemBar = nil
		tabs.removeFromSuperview()
		guard window != nil else { return }
		Task {
			// When the app opens, the system adds its bar a moment later.
			for _ in 0..<20 where systemBar == nil && window != nil {
				replaceTheSystemBar()
				try? await Task.sleep(for: .milliseconds(100))
			}
		}
	}

	private func replaceTheSystemBar() {
		guard let bar = window.flatMap(Self.tabBar(in:)) else { return }
		systemBar = bar
		bar.accessibilityElementsHidden = true
		tabs.frame = bar.frame
		tabs.autoresizingMask = [.flexibleWidth, .flexibleTopMargin]
		bar.superview?.insertSubview(tabs, aboveSubview: bar)
	}

	private static func tabBar(in view: UIView) -> UITabBar? {
		if let bar = view as? UITabBar { return bar }
		return view.subviews.lazy.compactMap(tabBar(in:)).first
	}
}

final class VoiceOverTabs: UIView {
	private let router: Router
	private let order: OrderStore
	/// The tab VoiceOver is on or last left, and when it left it.
	private var lastTab: AppTab?
	private var leftLastTab: ContinuousClock.Instant?

	/// Whether VoiceOver is on a tab, or left one just now.
	private var isAmongTabs: Bool {
		lastTab != nil && (leftLastTab.map { .now - $0 < .milliseconds(500) } ?? true)
	}

	init(router: Router, order: OrderStore) {
		self.router = router
		self.order = order
		super.init(frame: .zero)
		accessibilityContainerType = .semanticGroup
		// The Containers rotor goes to the start of a group: when it enters it,
		// and also before it leaves it upwards. So the first tab is there
		// twice: the entrance, read when VoiceOver comes from the page, and the
		// tab itself, there once VoiceOver is among the tabs. Back on the
		// entrance from a tab, VoiceOver can only be on its way up.
		accessibilityElements = [EntranceElement(tab: .menu, owner: self)] + AppTab.allCases.map { TabElement(tab: $0, owner: self) }
	}

	@available(*, unavailable)
	required init?(coder: NSCoder) { fatalError("Not used from a storyboard") }

	// MARK: - What the elements say and do

	/// "You are on the page Menu. Tab 2 of 3, Order, 3 items, not selected".
	/// The place and the state are in the label rather than left to the
	/// system, which would say them in another order.
	fileprivate func label(of tab: AppTab) -> String {
		var title = String(localized: tab.title)
		if tab == .order, order.itemCount > 0 {
			title += ", " + String(AttributedString(localized: "^[\(order.itemCount) item](inflect: true)").characters)
		}
		let place = (AppTab.allCases.firstIndex(of: tab) ?? 0) + 1
		return [
			String(localized: "You are on the page \(router.pageTitle)."),
			String(localized: "Tab \(place) of \(AppTab.allCases.count)") + ",",
			title + ",",
			router.tab == tab ? String(localized: "selected") : String(localized: "not selected"),
		].joined(separator: " ")
	}

	/// The tabs share the bar's width. Its lower part is the home indicator's.
	fileprivate func frame(of tab: AppTab) -> CGRect {
		var area = bounds.inset(by: UIEdgeInsets(top: 0, left: 0, bottom: safeAreaInsets.bottom, right: 0))
		area.size.width /= CGFloat(AppTab.allCases.count)
		area.origin.x += area.width * CGFloat(AppTab.allCases.firstIndex(of: tab) ?? 0)
		return UIAccessibility.convertToScreenCoordinates(area, in: self)
	}

	/// The first tab gives way to the entrance until VoiceOver is past it.
	fileprivate func isReachable(_ tab: AppTab) -> Bool {
		tab != .menu || isAmongTabs
	}

	/// Whether the entrance is only on the way up, with nothing to say.
	fileprivate var isEntranceAWayOut: Bool { isAmongTabs }

	fileprivate func select(_ tab: AppTab) {
		if router.tab == tab {
			// As with the system's bar, back to the tab's first page.
			router[tab] = []
			router.goToTitle()
		} else {
			// The page that shows takes VoiceOver to its title.
			router.tab = tab
		}
	}

	fileprivate func didFocus(_ tab: AppTab) {
		lastTab = tab
		leftLastTab = nil
	}

	fileprivate func didLeave(_ tab: AppTab) {
		if lastTab == tab { leftLastTab = .now }
	}

	fileprivate func didFocusEntrance() {
		if isAmongTabs { router.goToTitle() }
	}
}

private class TabElement: UIAccessibilityElement {
	let tab: AppTab
	fileprivate weak var owner: VoiceOverTabs?

	init(tab: AppTab, owner: VoiceOverTabs) {
		self.tab = tab
		self.owner = owner
		super.init(accessibilityContainer: owner)
		accessibilityTraits = .button
	}

	override var isAccessibilityElement: Bool {
		get { owner?.isReachable(tab) == true }
		set {}
	}

	override var accessibilityLabel: String? {
		get { owner?.label(of: tab) }
		set {}
	}

	override var accessibilityFrame: CGRect {
		get { owner?.frame(of: tab) ?? .zero }
		set {}
	}

	override func accessibilityActivate() -> Bool {
		owner?.select(tab)
		return true
	}

	override func accessibilityElementDidBecomeFocused() {
		super.accessibilityElementDidBecomeFocused()
		owner?.didFocus(tab)
	}

	override func accessibilityElementDidLoseFocus() {
		super.accessibilityElementDidLoseFocus()
		owner?.didLeave(tab)
	}
}

/// The first tab, as VoiceOver finds it coming from the page.
private final class EntranceElement: TabElement {
	override var isAccessibilityElement: Bool {
		get { true }
		set {}
	}

	override var accessibilityLabel: String? {
		get { owner?.isEntranceAWayOut == true ? " " : super.accessibilityLabel }
		set {}
	}

	override var accessibilityTraits: UIAccessibilityTraits {
		get { owner?.isEntranceAWayOut == true ? .none : .button }
		set {}
	}

	/// Among the tabs, a sliver at the edge: a finger finds the tab itself.
	override var accessibilityFrame: CGRect {
		get {
			var frame = super.accessibilityFrame
			if owner?.isEntranceAWayOut == true { frame.size.width = 1 }
			return frame
		}
		set {}
	}

	override func accessibilityElementDidBecomeFocused() {
		owner?.didFocusEntrance()
	}

	override func accessibilityElementDidLoseFocus() {}
}
