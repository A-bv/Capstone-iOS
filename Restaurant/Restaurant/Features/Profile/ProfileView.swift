import SwiftUI

/// Who's ordering, their details and addresses, payment methods and order
/// history, the restaurant, and logging out. A guest sees a way to sign in
/// instead of the account.
struct ProfileView: View {
	@Environment(AppModel.self) private var app
	@Environment(AccountStore.self) private var accounts
	@Environment(AddressBook.self) private var addresses
	@Environment(OrderTracker.self) private var tracker

	@State private var isTitleInBar = false
	@State private var isConfirmingLogOut = false
	@State private var isSigningIn = false
	@State private var isEditingDetails = false

	var body: some View {
		ScrollView {
			VStack(alignment: .leading, spacing: Spacing.xLarge) {
				ScreenHeader(title: "Profile", isTabRoot: true, isScrolledAway: $isTitleInBar)

				if accounts.isSignedIn {
					identity
					accountSection
				} else {
					signInCard
				}

				VStack(alignment: .leading, spacing: Spacing.medium) {
					SectionCaption("The restaurant")
					GroupCard {
						NavigationLink(value: Route.about) {
							RowLabel(title: "About Little Lemon", subtitle: "Hours, address and contact", systemImage: "fork.knife", tint: .brandDeep)
						}
					}
					.buttonStyle(.plain)
				}

				Button(accounts.isSignedIn ? "Log out" : "Leave guest mode", role: .destructive) {
					isConfirmingLogOut = true
				}
				.buttonStyle(.destructiveSurface)
				.padding(.top, Spacing.small)
			}
			.padding(.horizontal, Spacing.large)
			.padding(.bottom, Spacing.xxLarge)
		}
		.tabBarFade()
		.background(GoldenHourBackground())
		.barTitle("Profile", isShown: isTitleInBar)
		.sheet(isPresented: $isSigningIn) {
			SignInSheet {}
		}
		.sheet(isPresented: $isEditingDetails) {
			EditDetailsView(account: accounts.account)
		}
		.confirmationDialog(accounts.isSignedIn ? "Log out?" : "Leave guest mode?", isPresented: $isConfirmingLogOut, titleVisibility: .visible) {
			Button(accounts.isSignedIn ? "Log out" : "Leave", role: .destructive) { app.logOut() }
			Button("Stay", role: .cancel) {}
		} message: {
			Text("Your details stay off this iPhone until you sign up again. Your order in progress is cleared.")
		}
	}

	// MARK: - Guest

	/// A guest sees no account rows: there is nothing of theirs to show yet.
	private var signInCard: some View {
		VStack(alignment: .leading, spacing: Spacing.large) {
			VStack(alignment: .leading, spacing: Spacing.xSmall) {
				Text("Sign in to order")
					.font(.sectionTitle)
					.foregroundStyle(Color.ink)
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
				Button { isEditingDetails = true } label: {
					RowLabel(title: "Personal details", subtitle: detailsSummary, systemImage: "person.fill")
				}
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
		HStack(spacing: Spacing.large) {
			Avatar(initials: accounts.account?.initials, size: 72)
			VStack(alignment: .leading, spacing: 2) {
				// Accounts made before the name was asked for have none.
				Group {
					if let name = accounts.account?.name, !name.isEmpty {
						Text(verbatim: name)
					} else {
						Text("Your account")
					}
				}
					.font(.sectionTitle)
					.foregroundStyle(Color.ink)
					.lineLimit(2)
				Text(verbatim: accounts.account?.email ?? "")
					.font(.secondary)
					.foregroundStyle(Color.inkSecondary)
			}
			.frame(maxWidth: .infinity, alignment: .leading)
		}
		.padding(Spacing.large)
		.background(Color.surface, in: RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous))
		.overlay(RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous).strokeBorder(Color.hairline))
		.accessibilityElement(children: .combine)
	}

	private var detailsSummary: LocalizedStringKey {
		let count = addresses.addresses.count
		return count == 0 ? "Name, email, phone and addresses" : "Name, email, phone · ^[\(count) address](inflect: true)"
	}

	private var ordersSummary: LocalizedStringKey {
		if let active = tracker.activeOrder {
			return "\(active.status.title(for: active.fulfillment)) · Track it"
		}
		return tracker.orders.isEmpty ? "Track, receipts and reorder" : "^[\(tracker.orders.count) order](inflect: true) · Receipts and reorder"
	}
}
