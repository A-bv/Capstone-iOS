import Foundation
import Testing
import UIKit
@testable import Restaurant

@MainActor
struct LargeTitleTests {
	@Test func aLargeTitleGrowsToTwiceItsSize() {
		let normal = UIFont.display(compatibleWith: UITraitCollection(preferredContentSizeCategory: .large))
		let largest = UIFont.display(compatibleWith: UITraitCollection(preferredContentSizeCategory: .accessibilityExtraExtraExtraLarge))

		#expect(normal.fontName == "MarkaziText-SemiBold")
		#expect(normal.pointSize == 52)
		#expect(largest.pointSize >= 104)
	}

	@Test(arguments: [
		("fr", "Votre commande", "Votre com\u{AD}mande"),
		("fr", "Commande confirmée", "Com\u{AD}mande confir\u{AD}mée"),
		("en", "Order confirmed", "Or\u{AD}der con\u{AD}firmed"),
		("en", "Our menu", "Our menu"),
	])
	func aLongWordCanBeSplitInItsLanguage(language: String, title: String, split: String) {
		#expect(Hyphenation.softHyphenated(title, locale: Locale(identifier: language)) == split)
	}
}
