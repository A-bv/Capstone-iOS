import AuthenticationServices

/// Asks Apple whether an Apple ID still signs in to the app.
enum AppleIDCredential {
	/// False once the person revoked the app or the Apple ID is gone. True
	/// when Apple can't answer, offline for one, so no one is logged out for
	/// a lost connection.
	static func isActive(_ userID: String) async -> Bool {
		await withCheckedContinuation { continuation in
			ASAuthorizationAppleIDProvider().getCredentialState(forUserID: userID) { state, error in
				continuation.resume(returning: error != nil || !(state == .revoked || state == .notFound))
			}
		}
	}
}
