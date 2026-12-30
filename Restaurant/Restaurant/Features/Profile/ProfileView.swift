import SwiftUI

/// Who's ordering, their details and addresses, payment methods and order
/// history, the restaurant, and logging out. A guest sees a way to sign in
/// instead of the account.
struct ProfileView: View {
	@Environment(\.dynamicTypeSize) private var dynamicTypeSize
	@Environment(AppModel.self) private var app
	@Environment(AccountStore.self) private var accounts
	@Environment(AddressStore.self) private var addresses
	@Environment(TrackingStore.self) private var tracker

	@State private var isTitleInBar = false
	@State private var isConfirmingLogOut = false
	@State private var isSigningIn = false

	var body: some View {
		ScrollView {
			VStack(alignment: .leading, spacing: Spacing.large) {
				ScreenHeader(title: AppTab.profile.title, isTabRoot: true, isScrolledAway: $isTitleInBar)

				if accounts.isSignedIn {
					accountSection
						.voiceOverSection()
				} else {
					signInCard
						.voiceOverSection()
				}

				restaurantSection

				logOutButton
			}
			.padding(.horizontal, Spacing.large)
			.padding(.bottom, Spacing.large)
		}
		.scrollBounceBehavior(.basedOnSize)
		.tabBarFade()
		.background(GoldenHourBackground())
		.barTitle(AppTab.profile.title, isShown: isTitleInBar)
		.sheet(isPresented: $isSigningIn) {
			SignInSheet()
		}
		.tint(Color.brandText)
		// Its button in ink, not in iOS's destructive red, too pale to read, nor
		// in the page's tint.
		.confirmationDialog(accounts.isSignedIn ? "Log out?" : "Leave guest mode?", isPresented: $isConfirmingLogOut, titleVisibility: .visible) {
			Button(accounts.isSignedIn ? "Log out" : "Leave") { app.logOut() }
			Button("Stay", role: .cancel) {}
		} message: {
			Text(accounts.isSignedIn
				? "Your account, addresses, orders and ratings are removed from this iPhone. This can't be undone."
				: "Your order in progress is cleared.")
		}
		.tint(Color.ink)
	}

	private var restaurantSection: some View {
		VStack(alignment: .leading, spacing: Spacing.medium) {
			SectionCaption("The restaurant")
			GroupCard {
				NavigationLink(value: Route.about) {
					RowLabel(title: "About Little Lemon", subtitle: "Hours, address and contact", systemImage: "fork.knife", tint: .brandDeep)
				}
			}
			.buttonStyle(.plain)
		}
		.voiceOverSection()
	}

	private var logOutButton: some View {
		Button(accounts.isSignedIn ? "Log out" : "Leave guest mode", role: .destructive) {
			isConfirmingLogOut = true
		}
		.buttonStyle(.destructiveSurface)
		.voiceOverSection()
	}

	// MARK: - Guest

	/// A guest sees no account rows: there is nothing of theirs to show yet.
	private var signInCard: some View {
		VStack(alignment: .leading, spacing: Spacing.large) {
			VStack(alignment: .leading, spacing: Spacing.xSmall) {
				Text("Sign in to order")
					.font(.sectionTitle)
					.foregroundStyle(Color.ink)
					.accessibilityAddTraits(.isHeader)
				Text("Your details, addresses and orders appear here once you sign in.")
					.font(.secondary)
					.foregroundStyle(Color.inkSecondary)
					.fixedSize(horizontal: false, vertical: true)
			}
			Button("Sign in") { isSigningIn = true }
				.buttonStyle(.primary)
		}
		.padding(Spacing.large)
		.background(Color.surface, in: RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous))
		.overlay(RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous).strokeBorder(Color.hairline))
	}

	// MARK: - Account

	private var accountSection: some View {
		VStack(alignment: .leading, spacing: Spacing.medium) {
			SectionCaption("Account")
			GroupCard {
				// Who's signed in, as in Settings: the row opens their details.
				NavigationLink(value: Route.editDetails) {
					identity
				}
				// Where it leads, before "button" rather than after it.
				.accessibilityValue(Text("Personal details"))
				RowDivider()
				NavigationLink(value: Route.paymentMethods) {
					RowLabel(title: "Payment methods", subtitle: "Apple Pay and the demo card", systemImage: "creditcard.fill", tint: .terracotta)
				}
				RowDivider()
				NavigationLink(value: Route.orders) {
					RowLabel(title: "Order history", subtitle: ordersSummary, systemImage: "bag.fill", tint: .lemon, symbolColor: .lemonInk)
				}
			}
			.buttonStyle(.plain)
		}
	}

	// MARK: - Identity

	private var identity: some View {
		HStack(spacing: Spacing.medium) {
			AdaptiveRow(stacksFrom: .accessibility4, spacing: Spacing.medium, stackedSpacing: Spacing.small) { _ in
				Avatar(initials: accounts.account?.initials, size: 52)
				VStack(alignment: .leading, spacing: 2) {
					Text(verbatim: accounts.account?.name ?? "")
						.font(.body17Semibold)
						.foregroundStyle(Color.ink)
						.lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
					detailsSummary
						.font(.secondary)
						.foregroundStyle(Color.inkSecondary)
				}
				.frame(maxWidth: .infinity, alignment: .leading)
			}
			DisclosureChevron()
		}
		.padding(Spacing.medium)
		.contentShape(Rectangle())
		.accessibilityElement(children: .combine)
		.accessibilityInputLabels([Text(verbatim: accounts.account?.name ?? ""), Text("Personal details")])
	}

	/// The email, and how many addresses are saved once there are any.
	private var detailsSummary: Text {
		let email = accounts.account?.email ?? ""
		let count = addresses.addresses.count
		return count == 0 ? Text(verbatim: email) : Text("\(email) · ^[\(count) address](inflect: true)")
	}

	private var ordersSummary: LocalizedStringKey {
		if let active = tracker.activeOrder {
			return "\(active.status.title(for: active.fulfillment)) · Track it"
		}
		return tracker.orders.isEmpty ? "Track, receipts and reorder" : "^[\(tracker.orders.count) order](inflect: true) · Receipts and reorder"
	}
}
