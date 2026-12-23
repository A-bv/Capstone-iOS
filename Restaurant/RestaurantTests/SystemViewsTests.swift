import SwiftUI
import Testing
import UIKit
@testable import Restaurant

/// What the VoiceOver code expects of the system's own views. If a version of
/// iOS builds its tab bar or its scroll views another way, these fail first.
@MainActor
@Suite(.serialized)
struct SystemViewsTests {
	private let router = Router()

	@Test func theTabsTakeThePlaceOfTheSystemBar() async throws {
		let window = try show(TabView {
			Text(verbatim: "One").tabItem { Label("Menu", systemImage: "fork.knife") }
			Text(verbatim: "Two").tabItem { Label("Order", systemImage: "bag") }
			Text(verbatim: "Three").tabItem { Label("Profile", systemImage: "person") }
		}
		.background { VoiceOverTabBar(router: router, order: OrderStore()) })
		defer { window.isHidden = true }

		try await wait { find(VoiceOverTabs.self, in: window) != nil }
		let tabs = try #require(find(VoiceOverTabs.self, in: window), "iOS no longer has the tab bar the tabs are laid over")
		let bar = try #require(find(UITabBar.self, in: window))
		#expect(bar.accessibilityElementsHidden, "The tabs would be read twice")
		window.layoutIfNeeded()
		#expect(tabs.frame == bar.frame)

		let elements = try #require(tabs.accessibilityElements as? [NSObject])
		for element in elements {
			#expect(!element.accessibilityFrame.isEmpty)
			#expect(window.bounds.contains(element.accessibilityFrame))
		}

		// Each tab is where iOS draws it, and not on another one.
		#expect(tabs.systemButtons.count == 3, "iOS no longer draws one button per tab")
		let frames = AppTab.allCases.map(tabs.frame(of:))
		#expect(zip(frames, frames.dropFirst()).allSatisfy { $0.midX < $1.minX && $0.maxX < $1.midX })

		// VoiceOver turned off: the system's bar is back.
		find(TabBarReplacer.self, in: window)?.removeFromSuperview()
		#expect(!bar.accessibilityElementsHidden)
		#expect(find(VoiceOverTabs.self, in: window) == nil)
	}

	@Test func withoutASystemBarNothingIsReplaced() async throws {
		let window = try show(Text(verbatim: "No tabs").background { VoiceOverTabBar(router: router, order: OrderStore()) })
		defer { window.isHidden = true }

		try await wait { find(TabBarReplacer.self, in: window) != nil }
		try await Task.sleep(for: .milliseconds(300))
		#expect(find(VoiceOverTabs.self, in: window) == nil)
	}

	@Test func aScrolledPageGoesBackToItsTop() async throws {
		let window = try show(ScrollView { Color.clear.frame(height: 5000) })
		defer { window.isHidden = true }

		try await wait { (find(UIScrollView.self, in: window)?.contentSize.height ?? 0) >= 5000 }
		let page = try #require(find(UIScrollView.self, in: window), "SwiftUI no longer scrolls with a UIScrollView")
		page.contentOffset.y = 900
		VoiceOver.scrollPageToTop(in: window)
		#expect(page.contentOffset.y == -page.adjustedContentInset.top)
	}

	// MARK: - Helpers

	private func show(_ view: some View) throws -> UIWindow {
		let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
		let window = UIWindow(windowScene: scene)
		window.rootViewController = UIHostingController(rootView: view)
		window.isHidden = false
		return window
	}

	private func wait(until isDone: () -> Bool) async throws {
		for _ in 0..<50 where !isDone() { try await Task.sleep(for: .milliseconds(100)) }
	}

	private func find<Found: UIView>(_ type: Found.Type, in view: UIView) -> Found? {
		view as? Found ?? view.subviews.lazy.compactMap { find(type, in: $0) }.first
	}
}
