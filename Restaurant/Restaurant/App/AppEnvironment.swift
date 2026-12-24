import AuthenticationServices
import SwiftUI

extension View {
	/// Puts the app's stores and services in the environment, so any screen
	/// reads what it needs with `@Environment` and tests can swap them.
	func appEnvironment(_ model: AppModel) -> some View {
		environment(model)
			.environment(model.account)
			.environment(model.order)
			.environment(model.addresses)
			.environment(model.tracker)
			.environment(model.feedback)
			.environment(model.router)
			.environment(model.applePay)
			.environment(\.imageLoader, model.imageLoader)
			.task { await model.applePay.check() }
			.task { await model.checkAppleID() }
			.onReceive(NotificationCenter.default.publisher(for: ASAuthorizationAppleIDProvider.credentialRevokedNotification)) { _ in
				Task { await model.checkAppleID() }
			}
	}
}

private struct ImageLoaderKey: EnvironmentKey {
	/// For previews, which run without the app: their own pipeline, made once.
	static let defaultValue: any ImageLoading = ImagePipeline()
}

extension EnvironmentValues {
	/// Loads the dish photos: the app's `ImagePipeline`, from `AppModel`.
	var imageLoader: any ImageLoading {
		get { self[ImageLoaderKey.self] }
		set { self[ImageLoaderKey.self] = newValue }
	}
}
