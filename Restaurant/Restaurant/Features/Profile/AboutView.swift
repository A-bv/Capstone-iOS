import SwiftUI

/// The restaurant: what it is, when it's open, how to reach it, and the
/// app's legal pages and credits.
struct AboutView: View {
	@State private var isTitleInBar = false

	/// Example hours: Little Lemon is the restaurant of Meta's iOS course.
	private let hours: [(days: LocalizedStringKey, time: String)] = [
		("Monday to Thursday", "11:00 – 22:00"),
		("Friday and Saturday", "11:00 – 23:00"),
		("Sunday", "12:00 – 21:00"),
	]

	var body: some View {
		ScrollView {
			VStack(alignment: .leading, spacing: Spacing.xLarge) {
				ScreenHeader(
					title: "Little Lemon",
					subtitle: "A family-owned Mediterranean restaurant in Chicago, with traditional recipes served with a modern twist.",
					isScrolledAway: $isTitleInBar
				)
				hoursSection
				contactSection
				legalSection
			}
			.padding(.horizontal, Spacing.large)
			.padding(.bottom, Spacing.xxLarge)
		}
		.background(GoldenHourBackground())
		.barTitle(Route.about.title, isShown: isTitleInBar)
	}

	private var hoursSection: some View {
		VStack(alignment: .leading, spacing: Spacing.medium) {
			SectionCaption("Hours")
			VStack(spacing: Spacing.medium) {
				ForEach(hours, id: \.time) { entry in
					AdaptiveRow { isStacked in
						Text(entry.days)
							.font(.body17)
							.foregroundStyle(Color.ink)
						if !isStacked { Spacer() }
						Text(verbatim: entry.time)
							.font(.body17Semibold)
							.monospacedDigit()
							.foregroundStyle(Color.ink)
					}
					.frame(maxWidth: .infinity, alignment: .leading)
					.accessibilityElement(children: .combine)
				}
			}
			.padding(Spacing.large)
			.background(Color.surface, in: RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous))
			.overlay(RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous).strokeBorder(Color.hairline))
		}
		.voiceOverSection()
	}

	private var contactSection: some View {
		VStack(alignment: .leading, spacing: Spacing.medium) {
			SectionCaption("Contact")
			GroupCard {
				RowLabel(title: "Chicago, Illinois", subtitle: "Pickup at the counter", systemImage: "mappin.and.ellipse", showsChevron: false)
					.accessibilityElement(children: .combine)
				RowDivider()
				Link(destination: URL(string: "tel:+13125550100")!) {
					RowLabel(title: "(312) 555-0100", subtitle: "A demo number", systemImage: "phone.fill", tint: .sage, showsChevron: false)
				}
				.buttonStyle(.plain)
			}
		}
		.voiceOverSection()
	}

	/// The legal pages and the note under them. One section: the note has no
	/// title of its own.
	private var legalSection: some View {
		VStack(alignment: .leading, spacing: Spacing.xLarge) {
			VStack(alignment: .leading, spacing: Spacing.medium) {
				SectionCaption("Legal")
				GroupCard {
					NavigationLink(value: Route.legal(.privacy)) {
						RowLabel(title: "Privacy Policy", systemImage: "hand.raised.fill", tint: .brandDeep)
					}
					RowDivider()
					NavigationLink(value: Route.legal(.terms)) {
						RowLabel(title: "Terms of Sale", systemImage: "doc.text.fill", tint: .brandDeep)
					}
				}
				.buttonStyle(.plain)
			}

			VStack(alignment: .leading, spacing: Spacing.xSmall) {
				Text("Hours and phone are examples: Little Lemon is the restaurant of Meta's iOS Developer course. The menu and its photos come from the course's Working With Data API. Typefaces: Markazi Text and Karla, under the SIL Open Font License.")
				Text("Version \(version)")
			}
			.font(.secondary)
			.foregroundStyle(Color.inkSecondary)
			.fixedSize(horizontal: false, vertical: true)
			.padding(.horizontal, Spacing.xSmall)
		}
		.voiceOverSection()
	}

	private var version: String {
		let info = Bundle.main.infoDictionary
		let short = info?["CFBundleShortVersionString"] as? String ?? "1.0"
		let build = info?["CFBundleVersion"] as? String ?? "1"
		return "\(short) (\(build))"
	}
}
