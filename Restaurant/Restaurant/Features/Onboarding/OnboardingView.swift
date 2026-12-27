import SwiftUI

/// The first screen: the restaurant's photo, then Sign in with Apple or an
/// email, all on one screen. "Just browsing" opens the menu without an account;
/// signing in is asked for later, at payment.
struct OnboardingView: View {
	@Environment(AccountStore.self) private var accounts
	@State private var viewModel = OnboardingViewModel()
	@State private var legalPage: LegalPage?
	@Environment(\.verticalSizeClass) private var verticalSizeClass
	@State private var isKeyboardUp = false
	@State private var heroMinY: CGFloat = 0
	@State private var heroTextHeight: CGFloat = 0
	/// The iPhone SE's screen is too short for the full hero and the form.
	@State private var isShortScreen = false
	/// The screen's height above the home indicator: the photo takes what the
	/// form leaves, so the form ends at the bottom with no empty band.
	@State private var visibleHeight: CGFloat = 0

	var body: some View {
		ScrollViewReader { proxy in
			ScrollView {
				VStack(spacing: 0) {
					hero
						.voiceOverSection()
						.frame(maxHeight: .infinity)
					form
						.fixedSize(horizontal: false, vertical: true)
						.padding(.top, -CornerRadius.sheet)
				}
				.frame(minHeight: visibleHeight)
			}
			.scrollDismissesKeyboard(.interactively)
			.keyboardAction("Continue", isShown: $isKeyboardUp, isEnabled: viewModel.canContinue, because: "Inactive until you enter a valid email", scroll: proxy) {
				viewModel.signUp(with: accounts)
			}
		}
		// The sheet's own colour, under the home indicator.
		.background(Color.groundTop)
		.modifier(NoBottomEdgeEffect())
		.ignoresSafeArea(edges: .top)
		.onGeometryChange(for: CGFloat.self) { proxy in
			// The page runs under the status bar, so its top inset is page too.
			proxy.size.height + proxy.safeAreaInsets.top
		} action: { newValue in
			visibleHeight = newValue
			isShortScreen = newValue < 700
		}
		.sheet(item: $legalPage) { page in
			NavigationStack {
				LegalView(page: page)
					.toolbar {
						ToolbarItem(placement: .confirmationAction) {
							Button("Done") { legalPage = nil }
						}
					}
			}
				.presentationDetents([.medium, .large])
		}
		.sensoryFeedback(.success, trigger: accounts.isSignedIn)
	}

	/// The photo is the hero's background, so the hero grows with its text at
	/// large Dynamic Type sizes instead of pushing the text off the photo.
	private var hero: some View {
		VStack(alignment: .leading, spacing: Spacing.small) {
			Spacer(minLength: isShortScreen ? 72 : 96)
			VStack(alignment: .leading, spacing: Spacing.small) {
				if !isShortScreen {
					Text("Mediterranean · Chicago")
						.eyebrowStyle(.white.opacity(0.85))
						.accessibilityHidden(true)
				}
				Group {
					if isShortScreen {
						Text("Family recipes, delivered.")
							.font(.sectionTitle)
							.fixedSize(horizontal: false, vertical: true)
					} else {
						LargeTitle("Family recipes, delivered.")
					}
				}
					.foregroundStyle(.white)
					.shadow(color: .black.opacity(0.45), radius: 10)
					.accessibilityAddTraits(.isHeader)
					.screenTitle()
			}
			.padding(.bottom, CornerRadius.sheet + (isShortScreen ? Spacing.medium : Spacing.large))
			.onGeometryChange(for: CGFloat.self, of: \.size.height) { heroTextHeight = $0 }
		}
		.padding(.horizontal, Spacing.xLarge)
		// Short enough that the whole sign-in fits on one screen, down to the
		// iPhone SE, with no scrolling.
		.frame(maxWidth: .infinity, minHeight: verticalSizeClass == .compact ? 150 : isShortScreen ? 220 : 300, alignment: .bottomLeading)
		// Pulled down, the photo grows upward with the pull, so the top of the
		// screen never shows a band of the page's ground.
		.background {
			GeometryReader { proxy in
				HeroPhoto()
					.frame(width: proxy.size.width, height: proxy.size.height + heroStretch)
					.overlay { HeroScrim(textHeight: heroTextHeight) }
					.clipped()
					.offset(y: -heroStretch)
			}
			.ignoresSafeArea(edges: .horizontal)
			.accessibilityHidden(true)
		}
		.onGeometryChange(for: CGFloat.self) { proxy in
			proxy.frame(in: .scrollView).minY
		} action: { newValue in
			heroMinY = newValue
		}
		.overlay(alignment: .topLeading) {
			LogoBadge()
				.accessibilityHidden(true)
				.padding(.leading, Spacing.large)
				.padding(.top, isShortScreen ? 28 : 62)
		}
	}

	private var form: some View {
		VStack(alignment: .leading, spacing: isShortScreen ? Spacing.medium : Spacing.large) {
			VStack(alignment: .leading, spacing: 6) {
				Text("Get started")
					.font(.sectionTitle)
					.foregroundStyle(Color.ink)
					.accessibilityAddTraits(.isHeader)
				Text("Sign in to order and follow your orders.")
					.font(.secondary)
					.foregroundStyle(Color.inkSecondary)
			}
			.voiceOverSection()

			// Signing in switches the app to the menu by itself.
			SignInPanel(viewModel: viewModel, isButtonPinned: isKeyboardUp) {}

			Button { accounts.continueAsGuest() } label: {
				Text("Just browsing")
					.font(.body17Semibold)
					.foregroundStyle(Color.brandText)
					.frame(maxWidth: .infinity, minHeight: Metrics.minimumTapTarget)
					.contentShape(Rectangle())
			}
			.voiceOverSection()

			legalLine
		}
		.padding(isShortScreen ? Spacing.large : Spacing.xLarge)
		.padding(.horizontal, isShortScreen ? Spacing.small : 0)
		.background {
			UnevenRoundedRectangle(topLeadingRadius: CornerRadius.sheet, topTrailingRadius: CornerRadius.sheet, style: .continuous)
				.fill(Color.groundTop)
				.shadow(color: .black.opacity(0.18), radius: 24, y: -8)
				// Runs well past the form, so the sheet's lower edge and its
				// shadow never show on a tall screen.
				.padding(.bottom, -600)
				.ignoresSafeArea(edges: .horizontal)
		}
	}

	/// How far the screen is pulled down past its top.
	private var heroStretch: CGFloat { max(0, heroMinY) }

	/// Its links are underlined: their color alone is too close to the text's.
	private static let legalSentence: AttributedString = {
		var sentence = AttributedString(localized: "By continuing, you agree to the [Terms of Sale](littlelemon://legal/terms) and the [Privacy Policy](littlelemon://legal/privacy).")
		for run in sentence.runs where run.link != nil {
			sentence[run.range].underlineStyle = .single
		}
		return sentence
	}()

	/// One sentence with two links, so it wraps as text and translates whole.
	private var legalLine: some View {
		Text(Self.legalSentence)
			.font(.secondary)
			.foregroundStyle(Color.inkSecondary)
			.tint(Color.brandText)
			.multilineTextAlignment(.center)
			.frame(maxWidth: .infinity)
			.environment(\.openURL, OpenURLAction { url in
				legalPage = LegalPage(rawValue: url.lastPathComponent)
				return .handled
			})
			// The sentence and then its two links as buttons: VoiceOver would
			// read them as actions, after it, and the keyboard skips links in a
			// text. One over the other on the sentence, where the keyboard's
			// highlight shows.
			.accessibilityRepresentation {
				VStack(spacing: 0) {
					// A thin line at the top, so it's read before the links.
					Text("By continuing, you agree to the Terms of Sale and the Privacy Policy.")
						.frame(height: 1)
						.voiceOverSection()
					Button("Terms of Sale") { legalPage = .terms }
						.frame(maxWidth: .infinity, maxHeight: .infinity)
						.voiceOverSection()
					Button("Privacy Policy") { legalPage = .privacy }
						.frame(maxWidth: .infinity, maxHeight: .infinity)
						.voiceOverSection()
				}
			}
	}
}

#Preview {
	OnboardingView()
		.environment(AccountStore(defaults: UserDefaults(suiteName: "preview")!, appleUserID: KeychainStorage(key: "preview")))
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
