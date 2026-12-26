import SwiftUI
import UIKit

/// A title in the largest type of the app, 52 pt. It grows to twice that size
/// with the person's text setting. A word that no longer fits the width, such
/// as "Commande", is then split with a hyphen, as in a book.
struct LargeTitle: View {
	private let text: String

	@Environment(\.dynamicTypeSize) private var dynamicTypeSize

	init(_ title: LocalizedStringResource) {
		text = String(localized: title)
	}

	init(verbatim text: String) {
		self.text = text
	}

	var body: some View {
		if dynamicTypeSize.isAccessibilitySize {
			ViewThatFits(in: .horizontal) {
				// As wide as its widest word, so it is left out when that
				// word would break without a hyphen.
				title(breakableText)
					.frame(idealWidth: widestWord)
				title(Hyphenation.softHyphenated(breakableText))
					.accessibilityLabel(Text(verbatim: text))
			}
		} else {
			title(text)
		}
	}

	private func title(_ text: String) -> some View {
		Text(verbatim: text)
			.font(.display)
			.fixedSize(horizontal: false, vertical: true)
	}

	/// iOS keeps "12:35 PM" on one line, which is too wide at these sizes.
	private var breakableText: String {
		text.replacing("\u{202F}", with: " ")
	}

	private var widestWord: CGFloat {
		let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(dynamicTypeSize))
		let font = UIFont.display(compatibleWith: traits)
		let widths = breakableText.split(whereSeparator: \.isWhitespace).map { word in
			(String(word) as NSString).size(withAttributes: [.font: font]).width
		}
		return (widths.max() ?? 0).rounded(.up)
	}
}

enum Hyphenation {
	/// The text with an invisible hyphen wherever a word may be split. It
	/// shows only where a line ends on it.
	static func softHyphenated(_ text: String, locale: Locale = appLocale) -> String {
		// Word by word: in a sentence, iOS only looks at the last one.
		text.split(separator: " ", omittingEmptySubsequences: false)
			.map { split(String($0), locale: locale) }
			.joined(separator: " ")
	}

	private static func split(_ word: String, locale: Locale) -> String {
		let source = word as NSString
		let result = NSMutableString(string: word)
		let whole = CFRange(location: 0, length: source.length)
		var end = source.length
		while true {
			let place = CFStringGetHyphenationLocationBeforeIndex(source, end, whole, 0, locale as CFLocale, nil)
			guard place != kCFNotFound, place > 0, place < end else { break }
			result.insert("\u{00AD}", at: place)
			end = place
		}
		return result as String
	}

	/// The language the app shows, which can differ from the iPhone's region.
	private static var appLocale: Locale {
		Locale(identifier: Bundle.main.preferredLocalizations.first ?? "en")
	}
}
