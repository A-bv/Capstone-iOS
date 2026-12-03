import Foundation
import Testing
@testable import Restaurant

@MainActor
struct ProfileTests {
	private let defaults: UserDefaults
	private let jane = Account(name: "", email: "jane@example.com", phone: "3125550142")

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
		let accounts = AccountStore(defaults: defaults)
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

	@Test func aGuestWhoSavesGetsAnAccount() {
		let accounts = AccountStore(defaults: defaults)
		accounts.continueAsGuest()
		let form = EditDetailsViewModel(account: nil)

		form.email = "sam@example.com"
		form.phone = "(312) 555-0199"
		form.save(to: accounts)

		#expect(accounts.isSignedIn)
		#expect(!accounts.isGuest)
	}

	// MARK: - Orders

	@Test func orderingAgainAddsEveryDishOnTopOfTheCart() {
		let pasta = MenuDish(id: "Pasta", title: "Pasta", price: "10", description: "", imageURL: nil, category: "mains")
		let salad = MenuDish(id: "Greek Salad", title: "Greek Salad", price: "10", description: "", imageURL: nil, category: "starters")
		let order = OrderStore()
		order.add(pasta)

		order.reorder([OrderLine(dish: pasta, quantity: 2), OrderLine(dish: salad, quantity: 1)])

		#expect(order.quantity(of: pasta) == 3)
		#expect(order.quantity(of: salad) == 1)
	}

	// MARK: - Deleting the account

	@Test func deletingTheAccountErasesEverythingPersonal() {
		let app = AppModel(
			defaults: defaults,
			menuService: EmptyMenuService(),
			menuCache: CoreDataMenuCache(context: PersistenceController(inMemory: true).container.viewContext),
			activityPresenter: nil
		)
		app.account.update(jane)
		app.addresses.add(DeliveryAddress(label: "Home", street: "1 A St", details: "", city: "Chicago"))
		app.router.tab = .profile
		app.router.push(.about)

		app.deleteAccount()

		#expect(!app.account.isSignedIn)
		#expect(app.addresses.addresses.isEmpty)
		#expect(app.tracker.orders.isEmpty)
		#expect(app.router.path.isEmpty)
		#expect(AddressBook(defaults: defaults).addresses.isEmpty, "Nothing comes back after a relaunch")
	}
}

private struct EmptyMenuService: MenuService {
	func fetchMenu() async throws -> [MenuItem] { [] }
}
