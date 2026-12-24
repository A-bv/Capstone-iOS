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
	let imageLoader: any ImageLoading
	let applePay: ApplePayAvailability
	/// Whether Apple still lets the Apple ID with this user identifier sign
	/// in to the app. Tests pass their own answer.
	let isAppleIDActive: @Sendable (String) async -> Bool

	init(
		defaults: UserDefaults = .standard,
		menuService: MenuService = MenuServiceImpl(),
		menuCache: MenuCache = CoreDataMenuCache(),
		paymentService: PaymentService = SimulatedPaymentService(),
		imageLoader: any ImageLoading = ImagePipeline(),
		applePay: ApplePayAvailability? = nil,
		orderStepDuration: Duration = .seconds(25),
		activityPresenter: OrderActivityPresenting? = LiveActivityPresenter(),
		isAppleIDActive: @escaping @Sendable (String) async -> Bool = AppleIDCredential.isActive
	) {
		self.isAppleIDActive = isAppleIDActive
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
		self.imageLoader = imageLoader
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
	/// orders and reviews. With no server to find them again, logging out and
	/// deleting the account do the same: whoever signs in next must not see
	/// them. The menu cache stays, since it holds nothing personal.
	func logOut() {
		tracker.removeAll()
		addresses.removeAll()
		feedback.removeAll()
		order.clear()
		router.popToRoot()
		account.logOut()
	}

	func deleteAccount() {
		logOut()
	}

	/// Logs out an account made with Sign in with Apple once the person has
	/// stopped using their Apple ID with the app, in Settings or on another
	/// device, so a revoked Apple ID doesn't stay signed in.
	func checkAppleID() async {
		guard let userID = account.account?.appleUserID else { return }
		if await !isAppleIDActive(userID), account.account?.appleUserID == userID {
			logOut()
		}
	}
}
