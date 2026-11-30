import SwiftUI

/// A dish photo that fills whatever frame the caller gives it. While it loads
/// it shows the ground color; when the feed has no photo, or the photo fails,
/// it shows a calm placeholder instead of an empty box.
struct DishPhoto: View {
	let url: URL?

	var body: some View {
		// A plain rectangle takes exactly the caller's frame, and the photo
		// fills it as an overlay, so a wide photo can't push its container wider.
		Rectangle()
			.fill(Color.groundBottom)
			.overlay {
				if let url {
					AsyncImage(url: url, transaction: Transaction(animation: .easeOut(duration: 0.25))) { phase in
						switch phase {
						case .success(let image):
							image.resizable().scaledToFill()
						case .failure:
							PhotoPlaceholder()
						default:
							ProgressView().tint(Color.brand)
						}
					}
				} else {
					PhotoPlaceholder()
				}
			}
			.clipped()
	}
}

/// What a dish shows when the restaurant has no photo of it yet.
struct PhotoPlaceholder: View {
	var body: some View {
		ZStack {
			LinearGradient(
				colors: [Color.sage.opacity(0.18), Color.groundTop],
				startPoint: .topLeading,
				endPoint: .bottomTrailing
			)
			Image(systemName: "fork.knife")
				.font(.system(size: 34, weight: .regular))
				.foregroundStyle(Color.brand.opacity(0.7))
		}
		.accessibilityLabel(Text("No photo yet"))
	}
}

#Preview {
	DishPhoto(url: nil)
		.frame(width: 180, height: 200)
		.clipShape(RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous))
}
