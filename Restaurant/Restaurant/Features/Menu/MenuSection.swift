import Foundation

/// One course of the menu, such as Starters, with its dishes.
struct MenuSection: Identifiable, Equatable {
	/// The feed's category, such as "starters".
	let id: String
	/// The course name shown on screen, translated.
	let title: String
	let dishes: [MenuDish]
}
