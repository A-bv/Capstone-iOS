import SwiftUI

struct UserProfile: View {
	@Environment(AppModel.self) private var app
	@Environment(AccountStore.self) private var accounts

	var body: some View {
		NavigationStack {
			VStack(spacing: Spacing.xLarge) {
				if let account = accounts.account {
					VStack(spacing: Spacing.medium) {
						Text(account.initials)
							.font(.sectionTitle)
							.foregroundStyle(Color.lemon)
							.frame(width: 96, height: 96)
							.background(Color.brand, in: Circle())
							.accessibilityHidden(true)
						if !account.name.isEmpty {
							Text(account.name).font(.sectionTitle)
						}
						Text(account.email).font(.secondary).foregroundStyle(Color.inkSecondary)
					}
					.padding(.top, Spacing.xLarge)
				}

				Spacer()

				Button("Log out", role: .destructive) { app.logOut() }
					.buttonStyle(.destructiveSurface)
					.padding()
			}
			.frame(maxWidth: .infinity)
			.background(GoldenHourBackground())
			.navigationTitle("Profile")
		}
	}
}
