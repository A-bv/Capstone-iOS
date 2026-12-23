import SwiftUI

/// The two pages a store app must show. They say plainly what this demo does:
/// data stays on the phone, and no money is taken.
enum LegalPage: String, Hashable, Identifiable {
	case privacy
	case terms

	var id: Self { self }

	var title: LocalizedStringResource {
		switch self {
		case .privacy: "Privacy Policy"
		case .terms: "Terms of Sale"
		}
	}

	var paragraphs: [LocalizedStringKey] {
		switch self {
		case .privacy:
			[
				"Little Lemon keeps your email, phone number, name, delivery addresses, orders and reviews on this iPhone only.",
				"Nothing is sent to a server, sold or used to track you. The menu is downloaded from a public feed, and dish photos are loaded from it.",
				"Deleting your account in Profile › Personal details erases all of it from the app.",
			]
		case .terms:
			[
				"This app is a demo of an ordering app for Little Lemon, a family-owned Mediterranean restaurant in Chicago.",
				"Orders are not sent to the restaurant, and payments are simulated: no money is taken, whatever payment method you choose.",
				"Delivery fees, taxes and times shown in the app are examples.",
			]
		}
	}
}

struct LegalView: View {
	let page: LegalPage

	@State private var isTitleInBar = false

	var body: some View {
		ScrollView {
			VStack(alignment: .leading, spacing: Spacing.large) {
				ScreenHeader(title: page.title, isSection: false, isScrolledAway: $isTitleInBar)
				ForEach(Array(page.paragraphs.enumerated()), id: \.offset) { _, paragraph in
					Text(paragraph)
						.font(.body17)
						.foregroundStyle(Color.ink)
						.fixedSize(horizontal: false, vertical: true)
						.padding(.horizontal, Spacing.xSmall)
				}
			}
			.frame(maxWidth: .infinity, alignment: .leading)
			// One subject, one section: the title and its text.
			.voiceOverSection()
			.padding(.horizontal, Spacing.large)
			.padding(.bottom, Spacing.xxLarge)
		}
		.background(GoldenHourBackground())
		.barTitle(page.title, isShown: isTitleInBar)
	}
}

#Preview {
	NavigationStack { LegalView(page: .privacy) }
}
