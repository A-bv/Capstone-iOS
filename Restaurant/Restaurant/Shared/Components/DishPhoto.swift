import OSLog
import SwiftUI

/// A dish photo that fills whatever frame the caller gives it. While it loads
/// it shows the ground color; when the feed has no photo, the photo fails or
/// it's blank, it shows a calm placeholder instead of an empty box.
struct DishPhoto: View {
	let url: URL?

	private enum Phase: Equatable {
		case loading
		case loaded(UIImage)
		case missing
	}

	@State private var phase: Phase = .loading
	@Environment(\.imageLoader) private var imageLoader

	var body: some View {
		// A plain rectangle takes exactly the caller's frame, and the photo
		// fills it as an overlay, so a wide photo can't push its container wider.
		Rectangle()
			.fill(Color.groundBottom)
			.overlay {
				switch phase {
				case .loading:
					ProgressView().tint(Color.brandText)
				case .loaded(let image):
					Image(uiImage: image)
						.resizable()
						.scaledToFill()
						.accessibilityIgnoresInvertColors()
						.transition(.opacity)
				case .missing:
					PhotoPlaceholder()
				}
			}
			.clipped()
			// Clipping hides the overflow of a wide photo but doesn't stop it
			// catching taps, so the tappable area is pinned to the frame too.
			.contentShape(Rectangle())
			.task(id: url) { await load() }
	}

	private func load() async {
		guard let url else {
			phase = .missing
			return
		}
		do {
			let image = try await imageLoader.image(for: url)
			withAnimation(.easeOut(duration: 0.25)) { phase = .loaded(image) }
		} catch is CancellationError {
			// Scrolled away mid-load: stay loading, and retry when back.
		} catch let error as URLError where error.code == .cancelled {
			// Same as above, reported by URLSession.
		} catch {
			Self.logger.error("No photo for \(url.lastPathComponent, privacy: .public): \(String(describing: error), privacy: .public)")
			phase = .missing
		}
	}

	private static var logger: Logger {
		Logger(subsystem: Bundle.main.bundleIdentifier ?? "Restaurant", category: "DishPhoto")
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
				.foregroundStyle(Color.brandText.opacity(0.8))
		}
		.accessibilityLabel(Text("No photo yet"))
	}
}

#Preview {
	DishPhoto(url: nil)
		.frame(width: 180, height: 200)
		.clipShape(RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous))
}
