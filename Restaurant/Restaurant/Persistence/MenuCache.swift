import CoreData
import OSLog

/// The menu's on-device cache, stated in domain models so nothing above this
/// layer has to know the menu is stored in Core Data.
protocol MenuCache {
	func load() -> [MenuDish]
	func save(_ dishes: [MenuDish])
	func clear()
}

final class CoreDataMenuCache: MenuCache {
	private let context: NSManagedObjectContext
	private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "Restaurant", category: "MenuCache")

	init(context: NSManagedObjectContext = PersistenceController.shared.container.viewContext) {
		self.context = context
	}

	func load() -> [MenuDish] {
		let request: NSFetchRequest<Dish> = Dish.fetchRequest()
		request.sortDescriptors = [
			NSSortDescriptor(key: "title", ascending: true, selector: #selector(NSString.localizedStandardCompare))
		]
		do {
			return try context.fetch(request).map(Self.toDomain)
		} catch {
			logger.error("Failed to read the menu cache: \(error.localizedDescription, privacy: .public)")
			return []
		}
	}

	func save(_ dishes: [MenuDish]) {
		// Replace rather than append, so a reload can't duplicate the menu.
		deleteAll()
		for dish in dishes {
			let entity = Dish(context: context)
			entity.title = dish.title
			entity.price = dish.price
			entity.itemDescription = dish.description
			entity.image = dish.imageURL?.absoluteString
			entity.category = dish.category
		}
		persist()
	}

	func clear() {
		deleteAll()
		persist()
	}

	private func deleteAll() {
		let request: NSFetchRequest<Dish> = Dish.fetchRequest()
		(try? context.fetch(request))?.forEach(context.delete)
	}

	private func persist() {
		do {
			try context.save()
		} catch {
			logger.error("Failed to write the menu cache: \(error.localizedDescription, privacy: .public)")
		}
	}

	private static func toDomain(_ entity: Dish) -> MenuDish {
		DishFacts.corrected(MenuDish(
			id: entity.title ?? "",
			title: entity.title ?? "",
			price: entity.price ?? "",
			description: entity.itemDescription ?? "",
			imageURL: entity.image.flatMap { URL(string: $0) },
			category: entity.category ?? ""
		))
	}
}
