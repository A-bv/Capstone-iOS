import SwiftUI

/// The first screen: the restaurant's photo, then two details and you're in.
/// "Just browsing" opens the menu without an account; the details are asked
/// for later, at payment.
struct OnboardingView: View {
	@Environment(AccountStore.self) private var accounts
	@Environment(\.dynamicTypeSize) private var dynamicTypeSize
	@State private var viewModel = OnboardingViewModel()
	@State private var legalPage: LegalPage?
	@State private var showsSignInInfo = false
	@State private var isKeyboardUp = false

	var body: some View {
		ScrollViewReader { proxy in
			ScrollView {
				VStack(spacing: 0) {
					hero
					form
						.padding(.top, -CornerRadius.sheet)
				}
			}
			.scrollBounceBehavior(.basedOnSize)
			.scrollDismissesKeyboard(.interactively)
			.keyboardAction("Continue", isShown: $isKeyboardUp, isEnabled: viewModel.canContinue, scroll: proxy) {
				viewModel.signUp(with: accounts)
			}
		}
		// The sheet's own colour: on a tall iPhone the form ends above the
		// bottom edge, and the sheet should run on to it.
		.background(Color.groundTop)
		.modifier(NoBottomEdgeEffect())
		.ignoresSafeArea(edges: .top)
		.sheet(item: $legalPage) { page in
			NavigationStack { LegalView(page: page) }
				.presentationDetents([.medium, .large])
		}
		.alert("Accounts live on this iPhone", isPresented: $showsSignInInfo) {
			Button("OK", role: .cancel) {}
		} message: {
			Text("Little Lemon has no online accounts yet. Sign up again with the same email to keep ordering.")
		}
		.sensoryFeedback(.success, trigger: accounts.isSignedIn)
	}

	/// The photo is the hero's background, so the hero grows with its text at
	/// large Dynamic Type sizes instead of pushing the text off the photo.
	private var hero: some View {
		VStack(alignment: .leading, spacing: Spacing.small) {
			Spacer(minLength: 120)
			Text("Mediterranean · Chicago")
				.eyebrowStyle(.white.opacity(0.85))
			Text("Family recipes, delivered.")
				.font(.display)
				.foregroundStyle(.white)
				.shadow(color: .black.opacity(0.45), radius: 10)
				.fixedSize(horizontal: false, vertical: true)
				.accessibilityAddTraits(.isHeader)
		}
		.padding(.horizontal, Spacing.xLarge)
		.padding(.bottom, CornerRadius.sheet + Spacing.xLarge)
		.frame(maxWidth: .infinity, minHeight: 330, alignment: .bottomLeading)
		.background {
			Image("MenuHeaderImage")
				.resizable()
				.scaledToFill()
				.overlay { HeroScrim() }
				.accessibilityHidden(true)
		}
		.clipped()
		.overlay(alignment: .topLeading) {
			LogoBadge()
				.padding(.leading, Spacing.large)
				.padding(.top, 62)
		}
	}

	private var form: some View {
		VStack(alignment: .leading, spacing: Spacing.xLarge) {
			VStack(alignment: .leading, spacing: 6) {
				Text("Get started")
					.font(.sectionTitle)
					.foregroundStyle(Color.ink)
					.accessibilityAddTraits(.isHeader)
				Text("Two details and you're ready to order.")
					.font(.secondary)
					.foregroundStyle(Color.inkSecondary)
			}

			ContactForm(viewModel: viewModel)

			Button("Continue") { viewModel.signUp(with: accounts) }
				.buttonStyle(.primary)
				.disabled(!viewModel.canContinue)
				.hiddenWhilePinned(isKeyboardUp)

			// Side by side, stacked at accessibility text sizes rather than
			// broken in the middle of a word.
			linksLayout {
				haveAnAccount
				Spacer(minLength: 0)
				justBrowsing
			}
			.font(.body17Semibold)
			.foregroundStyle(Color.brandText)
			.frame(minHeight: Metrics.minimumTapTarget)

			legalLine
		}
		.padding(Spacing.xLarge)
		.padding(.bottom, Spacing.large)
		.background {
			UnevenRoundedRectangle(topLeadingRadius: CornerRadius.sheet, topTrailingRadius: CornerRadius.sheet, style: .continuous)
				.fill(Color.groundTop)
				.shadow(color: .black.opacity(0.18), radius: 24, y: -8)
				// Runs well past the form, so the sheet's lower edge and its
				// shadow never show on a tall screen.
				.padding(.bottom, -600)
		}
	}

	/// One sentence with two links, so it wraps as text and translates whole.
	private var linksLayout: AnyLayout {
		dynamicTypeSize.isAccessibilitySize
			? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.medium))
			: AnyLayout(HStackLayout())
	}

	private var haveAnAccount: some View {
		Button("I have an account") { showsSignInInfo = true }
	}

	private var justBrowsing: some View {
		Button("Just browsing") { accounts.continueAsGuest() }
	}

	private var legalLine: some View {
		Text("By continuing, you agree to the [Terms of Sale](littlelemon://legal/terms) and the [Privacy Policy](littlelemon://legal/privacy).")
			.font(.secondary)
			.foregroundStyle(Color.inkSecondary)
			.tint(Color.brandText)
			.multilineTextAlignment(.center)
			.frame(maxWidth: .infinity)
			.environment(\.openURL, OpenURLAction { url in
				legalPage = LegalPage(rawValue: url.lastPathComponent)
				return .handled
			})
	}
}

#Preview {
	OnboardingView()
		.environment(AccountStore(defaults: UserDefaults(suiteName: "preview")!))
}

/// iOS 26 greys the bottom of a scroll view under the home indicator. The
/// sign-up sheet runs to that edge, so the band would only cut it.
private struct NoBottomEdgeEffect: ViewModifier {
	func body(content: Content) -> some View {
		if #available(iOS 26.0, *) {
			content.scrollEdgeEffectHidden(true, for: .bottom)
		} else {
			content
		}
	}
}
