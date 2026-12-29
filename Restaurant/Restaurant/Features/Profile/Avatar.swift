import SwiftUI

/// The person's initials in lemon on olive, or a person symbol for a guest.
struct Avatar: View {
	let initials: String?
	var size: CGFloat = 36

	var body: some View {
		Group {
			if let initials {
				Text(verbatim: initials)
					.font(size > 60 ? .sectionTitle : .secondaryBold)
					.foregroundStyle(Color.lemon)
					.lineLimit(1)
					.minimumScaleFactor(0.3)
					.padding(.horizontal, Spacing.small)
			} else {
				Image(systemName: "person.fill")
					.font(.system(size: size * 0.45, weight: .semibold))
					.foregroundStyle(Color.lemon)
			}
		}
		.frame(width: size, height: size)
		// Olive into the deep olive: on plain olive the lemon initials
		// measure only 4.5:1.
		.background(LinearGradient(colors: [.brand, .brandDeep], startPoint: .top, endPoint: .bottom), in: Circle())
		.accessibilityHidden(true)
	}
}
