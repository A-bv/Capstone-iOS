import SwiftUI

/// Behind the avatar: who's ordering, their details, addresses, payment
/// methods and orders, the restaurant, and logging out.
struct ProfileView: View {
	@Environment(AppModel.self) private var app
	@Environment(AccountStore.self) private var accounts
	@Environment(AddressBook.self) private var addresses
	@Environment(OrderTracker.self) private var tracker

	@State private var isTitleInBar = false
	@State private var isConfirmingLogOut = false

	var body: some View {
		ScrollView {
			VStack(alignment: .leading, spacing: Spacing.xLarge) {
				ScreenHeader(title: "Profile", isTabRoot: true, isScrolledAway: $isTitleInBar)
				identity

				VStack(alignment: .leading, spacing: Spacing.medium) {
					SectionCaption("Account")
					GroupCard {
						NavigationLink(value: Route.editDetails) {
							RowLabel(title: "Personal details", subtitle: accounts.isSignedIn ? "Name, email and phone" : "Add your email and phone", systemImage: "person.fill")
						}
						RowDivider()
						NavigationLink(value: Route.addresses) {
							RowLabel(title: "Delivery addresses", subtitle: addressesSummary, systemImage: "house.fill", tint: .sage)
						}
						RowDivider()
						NavigationLink(value: Route.paymentMethods) {
							RowLabel(title: "Payment methods", subtitle: "Apple Pay and the demo card", systemImage: "creditcard.fill", tint: .terracotta)
						}
						RowDivider()
						NavigationLink(value: Route.orders) {
							RowLabel(title: "Orders", subtitle: ordersSummary, systemImage: "bag.fill", tint: .lemon, symbolColor: .lemonInk)
						}
					}
					.buttonStyle(.plain)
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
		.confirmationDialog(accounts.isSignedIn ? "Log out?" : "Leave guest mode?", isPresented: $isConfirmingLogOut, titleVisibility: .visible) {
			Button(accounts.isSignedIn ? "Log out" : "Leave", role: .destructive) { app.logOut() }
			Button("Stay", role: .cancel) {}
		} message: {
			Text("Your details stay off this iPhone until you sign up again. Your order in progress is cleared.")
		}
	}

	// MARK: - Identity

	@ViewBuilder
	private var identity: some View {
		HStack(spacing: Spacing.large) {
			Avatar(initials: accounts.account?.initials, size: 72)
			VStack(alignment: .leading, spacing: 2) {
				if let account = accounts.account {
					Group {
						if account.name.isEmpty {
							Text("Your account")
						} else {
							Text(verbatim: account.name)
						}
					}
					.font(.sectionTitle)
					.foregroundStyle(Color.ink)
					.lineLimit(2)
					Text(verbatim: account.email)
						.font(.secondary)
						.foregroundStyle(Color.inkSecondary)
				} else {
					Text("Guest")
						.font(.sectionTitle)
						.foregroundStyle(Color.ink)
					Text("Add your details to order faster.")
						.font(.secondary)
						.foregroundStyle(Color.inkSecondary)
				}
			}
			.frame(maxWidth: .infinity, alignment: .leading)
		}
		.padding(Spacing.large)
		.background(Color.surface, in: RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous))
		.overlay(RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous).strokeBorder(Color.hairline))
		.accessibilityElement(children: .combine)
	}

	private var addressesSummary: LocalizedStringKey {
		let labels = addresses.addresses.map(\.label)
		return labels.isEmpty ? "None saved yet" : "\(labels.formatted(.list(type: .and)))"
	}

	private var ordersSummary: LocalizedStringKey {
		if let active = tracker.activeOrder {
			return "\(active.status.title(for: active.fulfillment)) · Track it"
		}
		return tracker.orders.isEmpty ? "Track, receipts and reorder" : "^[\(tracker.orders.count) order](inflect: true) · Receipts and reorder"
	}
}
