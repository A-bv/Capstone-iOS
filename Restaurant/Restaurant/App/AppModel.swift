import Foundation
import Observation

/// Owns the app's stores and services and hands them to the screens through
/// the SwiftUI environment. The real app builds it with the live services; the
/// UI test app builds it with a fake feed and quick order steps.
@MainActor
@Observable
final class AppModel {
	let account: AccountStore
	let order: OrderStore
	let addresses: AddressBook
	let tracker: OrderTracker
	let feedback: FeedbackStore
	let router: Router
	let menuService: MenuService
	let menuCache: MenuCache
	let paymentService: PaymentService
	let applePay: ApplePayAvailability

	init(
		defaults: UserDefaults = .standard,
		menuService: MenuService = MenuServiceImpl(),
		menuCache: MenuCache = CoreDataMenuCache(),
		paymentService: PaymentService = SimulatedPaymentService(),
		applePay: ApplePayAvailability? = nil,
		orderStepDuration: Duration = .seconds(25),
		activityPresenter: OrderActivityPresenting? = LiveActivityPresenter()
	) {
		account = AccountStore(defaults: defaults)
		order = OrderStore()
		addresses = AddressBook(defaults: defaults)
		tracker = OrderTracker(defaults: defaults, stepDuration: orderStepDuration)
		tracker.activityPresenter = activityPresenter
		feedback = FeedbackStore(defaults: defaults)
		router = Router()
		self.menuService = menuService
		self.menuCache = menuCache
		self.paymentService = paymentService
		self.applePay = applePay ?? ApplePayAvailability()
	}

	/// Asks the system once whether Apple Pay can be used, and moves the
	/// chosen way to pay to the card when it can't.
	func checkApplePay() async {
		await applePay.check()
		if applePay.isAvailable == false, order.paymentMethod == .applePay {
			order.paymentMethod = .card
		}
	}

	/// Erases everything the app keeps about the person: account, addresses,
	/// orders and reviews. The menu cache stays, since it holds nothing personal.
	func deleteAccount() {
		tracker.removeAll()
		addresses.removeAll()
		feedback.removeAll()
		order.clear()
		router.popToRoot()
		account.logOut()
	}

	func logOut() {
		order.clear()
		router.popToRoot()
		account.logOut()
	}
}
