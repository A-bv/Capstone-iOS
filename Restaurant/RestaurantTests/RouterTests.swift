import Foundation
import Testing
@testable import Restaurant

@MainActor
struct RouterTests {
	private let router = Router()

	@Test func aNewOrderClosesTheLastConfirmation() {
		router.showConfirmation(for: UUID())
		router.tab = .menu

		router.closeConfirmation()

		#expect(router[.order].isEmpty)
		#expect(router.tab == .menu, "Adding a dish stays on the menu")
	}

	@Test func aNewOrderLeavesTheOtherScreensOpen() {
		let orderID = UUID()
		router.showTracking(for: orderID)

		router.closeConfirmation()

		#expect(router[.order] == [.tracking(orderID)])
	}
}
