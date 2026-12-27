import Foundation
import Testing
@testable import Restaurant

@MainActor
struct ProfileTests {
	private let defaults: UserDefaults
	private let appleUserID = MemorySecret()
	private let jane = Account(name: "Jane", email: "jane@example.com", phone: "3125550142")

	init() {
		let suite = "ProfileTests-\(UUID().uuidString)"
		defaults = UserDefaults(suiteName: suite)!
		defaults.removePersistentDomain(forName: suite)
	}

	// MARK: - Personal details

	@Test func theFormStartsWithTheSavedDetailsAndNothingToSave() {
		let form = EditDetailsViewModel(account: jane)

		#expect(form.email == "jane@example.com")
		#expect(!form.isDirty)
		#expect(!form.canSave)
	}

	@Test func savingANameUpdatesTheAccountAndSaysSaved() {
		let accounts = AccountStore(defaults: defaults, appleUserID: appleUserID)
		accounts.update(jane)
		let form = EditDetailsViewModel(account: jane)

		form.name = "  Jane Doe "
		#expect(form.canSave)
		form.save(to: accounts)

		#expect(accounts.account?.name == "Jane Doe")
		#expect(accounts.account?.initials == "JD")
		#expect(form.justSaved)
		#expect(!form.isDirty)

		form.didEdit()
		#expect(!form.justSaved)
	}

	@Test func anInvalidContactCannotBeSaved() {
		let form = EditDetailsViewModel(account: jane)
		form.email = "jane@"
		#expect(form.isDirty)
		#expect(!form.canSave)

		form.email = "jane@example.com"
		form.phone = "555"
		#expect(!form.canSave)
	}

	@Test func theNameIsRequiredAndThePhoneIsNot() {
		let form = EditDetailsViewModel(account: jane)
		form.name = " "
		#expect(!form.canSave)

		form.name = "Jane"
		form.phone = ""
		#expect(form.canSave, "A phone can be removed")
	}

	@Test func anAppleAccountKeepsItsAppleIDWhenEdited() {
		let accounts = AccountStore(defaults: defaults, appleUserID: appleUserID)
		var apple = jane
		apple.appleUserID = "apple-1"
		let form = EditDetailsViewModel(account: apple)
		#expect(!form.isDirty, "Nothing to save on opening")

		form.name = "Jane Doe"
		form.save(to: accounts)
		#expect(accounts.account?.appleUserID == "apple-1")
	}

	// MARK: - Orders

	@Test func orderingAgainFindsTheDishPhotoAfterAnUpdate() throws {
		let oldPhoto = URL(filePath: "/an/older/version/of/the/app/hummus.jpg")
		let hummus = try #require(HouseMenu.dishes.first { $0.id == "Hummus" })
		let saved = MenuDish(id: hummus.id, title: hummus.title, price: hummus.price, description: "", imageURL: oldPhoto, category: hummus.category)
		let order = OrderStore()
		order.reorder([OrderLine(dish: saved, quantity: 1)])

		#expect(order.lines.first?.dish.imageURL == DishFacts.corrected(hummus).imageURL)
		#expect(order.lines.first?.dish.imageURL != oldPhoto)
	}

	@Test func orderingAgainAddsEveryDishOnTopOfTheCart() {
		let pasta = MenuDish(id: "Pasta", title: "Pasta", price: "10", description: "", imageURL: nil, category: "mains")
		let salad = MenuDish(id: "Greek Salad", title: "Greek Salad", price: "10", description: "", imageURL: nil, category: "starters")
		let order = OrderStore()
		order.add(pasta)

		order.reorder([OrderLine(dish: pasta, quantity: 2), OrderLine(dish: salad, quantity: 1)])

		#expect(order.quantity(of: pasta) == 3)
		#expect(order.quantity(of: salad) == 1)
	}

	@Test func orderingAgainUsesTodaysMenu() {
		func dish(_ title: String, price: String) -> MenuDish {
			MenuDish(id: title, title: title, price: price, description: "", imageURL: nil, category: "mains")
		}
		let app = app(appleIDActive: true)
		app.menuCache.save([dish("Pasta", price: "12")])
		let placed = app.tracker.place(
			lines: [
				OrderLine(dish: dish("Pasta", price: "10"), quantity: 2),
				OrderLine(dish: dish("Moussaka", price: "14"), quantity: 1),
				OrderLine(dish: dish("Hummus", price: "5"), quantity: 1),
			],
			pricing: OrderPricing(subtotal: 39, fulfillment: .pickup, tip: .none), fulfillment: .pickup, address: nil, paymentMethod: .card
		)

		#expect(app.orderAgain(placed) == ["Moussaka"], "The dish the menu no longer has is named")
		#expect(app.order.lines.map(\.dish.id) == ["Pasta", "Hummus"])
		#expect(app.order.lines.map(\.dish.price) == ["12", "8"], "At today's prices, the house's own dishes too")
	}

	@Test func orderingAgainWithoutAMenuKeepsTheSavedDishes() {
		let app = app(appleIDActive: true)
		let moussaka = MenuDish(id: "Moussaka", title: "Moussaka", price: "14", description: "", imageURL: nil, category: "mains")
		let placed = app.tracker.place(lines: [OrderLine(dish: moussaka, quantity: 1)], pricing: OrderPricing(subtotal: 14, fulfillment: .pickup, tip: .none), fulfillment: .pickup, address: nil, paymentMethod: .card)

		#expect(app.orderAgain(placed).isEmpty)
		#expect(app.order.lines.map(\.dish.price) == ["14"])
	}

	// MARK: - Sign in with Apple

	private func app(appleIDActive: Bool) -> AppModel {
		AppModel(
			defaults: defaults,
			appleUserID: appleUserID,
			menuService: EmptyMenuService(),
			menuCache: CoreDataMenuCache(context: PersistenceController(inMemory: true).container.viewContext),
			activityPresenter: nil,
			isAppleIDActive: { _ in appleIDActive }
		)
	}

	@Test func aRevokedAppleIDIsLoggedOut() async {
		let app = app(appleIDActive: false)
		app.account.signUp(name: "Jane", email: "jane@privaterelay.appleid.com", appleUserID: "001.apple")

		await app.checkAppleID()

		#expect(!app.account.isSignedIn)
	}

	@Test func anActiveAppleIDOrAnEmailAccountStaysSignedIn() async {
		let active = app(appleIDActive: true)
		active.account.signUp(name: "Jane", email: "jane@privaterelay.appleid.com", appleUserID: "001.apple")
		await active.checkAppleID()
		#expect(active.account.isSignedIn)

		let email = app(appleIDActive: false)
		email.account.signUp(name: "Jane", email: "jane@example.com")
		await email.checkAppleID()
		#expect(email.account.isSignedIn, "Only accounts made with Apple are checked")
	}

	// MARK: - Logging out and deleting the account

	/// Both erase the same: whoever signs in next must see nothing of the
	/// person before.
	@Test(arguments: [AppModel.logOut, AppModel.deleteAccount])
	func leavingErasesEverythingPersonal(leave: @MainActor (AppModel) -> () -> Void) {
		let app = app(appleIDActive: true)
		app.account.update(jane)
		app.addresses.add(DeliveryAddress(street: "1 A St", city: "Chicago"))
		let placed = app.tracker.place(lines: [], pricing: OrderPricing(subtotal: 10, fulfillment: .pickup, tip: .none), fulfillment: .pickup, address: nil, paymentMethod: .card)
		app.feedback.submit(Feedback(orderID: placed.id, rating: 5, highlights: [], note: "", date: .now))
		app.order.kitchenNote = "Nut allergy"
		app.router.tab = .profile
		app.router.push(.about)
		app.router.presentedDish = MenuDish(id: "Pasta", title: "Pasta", price: "10", description: "", imageURL: nil, category: "mains")

		leave(app)()

		#expect(!app.account.isSignedIn)
		#expect(app.addresses.addresses.isEmpty)
		#expect(app.tracker.orders.isEmpty)
		#expect(app.feedback.entries.isEmpty)
		#expect(app.order.kitchenNote.isEmpty)
		#expect(app.router.path.isEmpty)
		#expect(app.router.presentedDish == nil)
		// Nothing comes back after a relaunch.
		#expect(AddressStore(defaults: defaults).addresses.isEmpty)
		#expect(TrackingStore(defaults: defaults, autoAdvance: false).orders.isEmpty)
		#expect(FeedbackStore(defaults: defaults).entries.isEmpty)
	}
}

private struct EmptyMenuService: MenuService {
	func fetchMenu() async throws -> [MenuItem] { [] }
}
