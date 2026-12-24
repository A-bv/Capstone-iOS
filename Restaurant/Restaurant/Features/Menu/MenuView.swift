import SwiftUI

/// The home of the app: the restaurant, then its menu by course. The course
/// bar sticks under the navigation bar, follows the scroll, and jumps to a
/// course when tapped.
struct MenuView: View {
	@Bindable var viewModel: MenuViewModel

	@Environment(TrackingStore.self) private var tracker

	@Environment(\.verticalSizeClass) private var verticalSizeClass
	@State private var topInset: CGFloat = 0
	@State private var isHeroUnderBar = true
	@State private var viewportHeight: CGFloat = 0
	@State private var heroViewport: CGFloat = 0
	@State private var courseBarTop: CGFloat = 0
	@State private var contentBottom: CGFloat = .infinity
	@State private var sectionTops: [MenuSection.ID: CGFloat] = [:]
	@FocusState private var isSearching: Bool
	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	@Environment(\.dynamicTypeSize) private var dynamicTypeSize
	/// Whether "Try again" was tapped and the answer is still to come.
	@State private var isRetrying = false

	/// The course bar's height, so a course scrolled to lands just below it.
	private let courseBarHeight: CGFloat = 72

	/// The bottom inset with the tab bar showing: the bar and the home
	/// indicator.
	private let tabBarInset: CGFloat = 83

	var body: some View {
		ScrollViewReader { proxy in
			ScrollView {
				// A plain stack, not a lazy one: the menu is short, and with
				// every row laid out a tapped course scrolls to its exact
				// place. A lazy stack only estimates where rows are.
				VStack(alignment: .leading, spacing: 0) {
					MenuHero(topInset: topInset, height: heroHeight, isUnderBar: $isHeroUnderBar)
						.voiceOverSection()

					MenuSearchField(text: $viewModel.searchText, isFocused: $isSearching)
						.voiceOverSection()
						.padding(.horizontal, Spacing.large)
						.padding(.top, -28)

					if dynamicTypeSize.putsBarsInPage, let active = shownOrder {
						activeOrderPill(active)
							.padding(.top, Spacing.medium)
					}

					if showsCourseBar {
						// Where the bar sits in the flow. Once that passes
						// the top, the bar is moved down by as much, so it
						// stays under the navigation bar.
						Color.clear
							.frame(height: 0)
							.onGeometryChange(for: CGFloat.self) { proxy in
								proxy.frame(in: .scrollView).minY
							} action: { newValue in
								courseBarTop = newValue
							}
						courseBar(proxy)
							.offset(y: max(0, -courseBarTop))
							.zIndex(1)
					}

					content

					// Marks the end of the menu, so the last course counts as
					// current once the menu is scrolled to the bottom.
					Color.clear
						.frame(height: 1)
						.onGeometryChange(for: CGFloat.self) { proxy in
							proxy.frame(in: .scrollView).maxY
						} action: { newValue in
							contentBottom = newValue
						}

					// The space that lets the last course reach the top,
					// signed with the restaurant's lemon rather than left bare.
					MenuFooter()
						.frame(maxWidth: .infinity, minHeight: endPadding, alignment: .top)
				}
			}
			.scrollDismissesKeyboard(.immediately)
			// "Try again" goes away once tapped, and the answer comes later.
			.onChange(of: viewModel.state) { _, state in
				switch state {
				case .loading where isRetrying:
					VoiceOver.announce(String(localized: "Loading the menu…"))
				case .loaded where isRetrying:
					isRetrying = false
					VoiceOver.announce(viewModel.isMenuEmpty ? Self.emptyMenuMessage : String(localized: "Menu loaded"))
				case .failed(let message) where viewModel.dishes.isEmpty:
					isRetrying = false
					VoiceOver.announce(message)
				default: break
				}
			}
			// The results change below the field, away from VoiceOver: said
			// once typing pauses, and not when the screen comes back.
			.task(id: viewModel.query) {
				guard isSearching, !viewModel.query.isEmpty else { return }
				try? await Task.sleep(for: .seconds(1))
				guard !Task.isCancelled, !viewModel.dishes.isEmpty else { return }
				let count = viewModel.filteredDishes.count
				VoiceOver.announce(count == 0
					? String(localized: "No results")
					: String(AttributedString(localized: "^[\(count) result](inflect: true)").characters))
			}
			.onGeometryChange(for: [CGFloat].self) { proxy in
				[proxy.safeAreaInsets.top, proxy.size.height, proxy.safeAreaInsets.bottom]
			} action: { newValue in
				topInset = newValue[0]
				viewportHeight = newValue[1]
				// The space between the bars as it is with the tab bar
				// showing. A pushed screen hides the tab bar; following
				// that would resize the photo and shift the menu on return.
				let screen = newValue[1] + newValue[0] + newValue[2]
				heroViewport = screen - newValue[0] - max(newValue[2], tabBarInset)
			}
			.tabBarFade()
		}
		.background(GoldenHourBackground())
		.navigationBarTitleDisplayMode(.inline)
		.toolbarBackground(.hidden, for: .navigationBar)
		// White status bar text over the photo, the usual one over the page.
		.toolbarColorScheme(isHeroUnderBar ? .dark : nil, for: .navigationBar)
		.modifier(TopEdgeEffect(isHidden: isHeroUnderBar))
		.toolbar { toolbar }
		.bottomBar {
			if let active = shownOrder {
				activeOrderPill(active)
					.transition(.move(edge: .bottom).combined(with: .opacity))
			}
		}
		.animation(reduceMotion ? nil : .snappy, value: tracker.activeOrder?.id)
		.animation(reduceMotion ? nil : .snappy, value: isSearching)
		.onAppear { viewModel.getMenuData() }
		.onDisappear { viewModel.cancelLoading() }
	}

	/// The photo takes what the screen has left once the search field, the
	/// course bar and one row of dishes (382 points at the default text
	/// size) are placed above the tab bar: taller on a tall iPhone, shorter
	/// on a small one, and just enough for the title on an iPhone on its side.
	private var heroHeight: CGFloat {
		if verticalSizeClass == .compact { return 110 }
		guard heroViewport > 0 else { return 240 }
		// The measured height is the space between the bars already.
		let free = heroViewport - 382 - Spacing.medium
		return min(340, max(200, free))
	}

	/// Room after the last course, enough for its title to reach the course
	/// bar. Without it a short menu ends early, and tapping a course near
	/// the end couldn't bring it up.
	private var endPadding: CGFloat {
		guard showsCourseBar, let last = viewModel.sections.last, let top = sectionTops[last.id], contentBottom.isFinite else {
			return Spacing.xxxLarge
		}
		let lastHeight = contentBottom - top
		return max(Spacing.xxxLarge, viewportHeight - courseBarHeight - lastHeight)
	}

	// MARK: - Content

	@ViewBuilder
	private var content: some View {
		if case .failed(let message) = viewModel.state, viewModel.dishes.isEmpty {
			unavailableMenu(message, systemImage: "wifi.exclamationmark")
		} else if viewModel.isMenuEmpty {
			unavailableMenu(Self.emptyMenuMessage, systemImage: "fork.knife")
		} else if viewModel.dishes.isEmpty {
			ProgressView {
				Text("Loading the menu…")
					.font(.body17)
					.foregroundStyle(Color.inkSecondary)
			}
			.tint(Color.brandText)
			.frame(maxWidth: .infinity)
			.voiceOverSection()
			.padding(.top, 80)
		} else if viewModel.sections.isEmpty {
			// The system's own search view, in the app's ink: its grey is too
			// faint on the warm ground.
			ContentUnavailableView {
				Label("No results for “\(viewModel.query)”", systemImage: "magnifyingglass")
					.foregroundStyle(Color.ink)
			} description: {
				Text("Check the spelling or try another dish.")
					.font(.body17)
					.foregroundStyle(Color.inkSecondary)
			}
			.voiceOverSection()
			.padding(.top, Spacing.xxLarge)
		} else {
			ForEach(viewModel.sections) { section in
				// The scroll target of the course: a row of its own, so the
				// lazy stack always finds it, with no height, so it can be
				// placed exactly under the course bar.
				Color.clear
					.frame(height: 0)
					.id(Self.anchorID(section.id))
				courseSection(section)
			}
		}
	}

	private static var emptyMenuMessage: String { String(localized: "There are no dishes on the menu right now.") }

	/// Why there is no menu to show, with a way to ask for it again.
	private func unavailableMenu(_ message: String, systemImage: String) -> some View {
		ContentUnavailableView {
			Label("Menu unavailable", systemImage: systemImage)
				.foregroundStyle(Color.ink)
		} description: {
			// The system's secondary grey measures 2.5:1 on the warm ground.
			Text(message)
				.font(.body17)
				.foregroundStyle(Color.inkSecondary)
		} actions: {
			Button("Try again") {
				isRetrying = true
				viewModel.getMenuData()
			}
				.buttonStyle(.primary)
		}
		.voiceOverSection()
		.padding(.top, Spacing.xxxLarge)
	}

	private func courseSection(_ section: MenuSection) -> some View {
		VStack(alignment: .leading, spacing: Spacing.large) {
			HStack(alignment: .firstTextBaseline) {
				Text(verbatim: section.title)
					.font(.sectionTitle)
					.foregroundStyle(Color.ink)
					.accessibilityAddTraits(.isHeader)
				Spacer()
				Text("^[\(section.dishes.count) dish](inflect: true)")
					.font(.secondary)
					.foregroundStyle(Color.inkSecondary)
			}
			.padding(.horizontal, Spacing.xSmall)

			dishGrid(section.dishes)
		}
		.voiceOverSection()
		.padding(.horizontal, Spacing.large)
		// The first course sits close under the course bar; the next ones
		// get more air, so each reads as its own part of the menu.
		.padding(.top, section.id == viewModel.sections.first?.id ? Spacing.large : Spacing.xxLarge)
		.onGeometryChange(for: CGFloat.self) { proxy in
			proxy.frame(in: .scrollView).minY
		} action: { newValue in
			sectionTops[section.id] = newValue
		}
	}

	/// Two columns of tiles. A course with an odd count shows its last dish
	/// wide, so no card sits alone in a row. At accessibility text sizes every
	/// card is wide, so a dish's name isn't broken in the middle of a word.
	private func dishGrid(_ dishes: [MenuDish]) -> some View {
		let pairedCount = dynamicTypeSize.isAccessibilitySize ? 0
			: dishes.count.isMultiple(of: 2) ? dishes.count : dishes.count - 1
		return VStack(spacing: Spacing.medium) {
			LazyVGrid(columns: [GridItem(.flexible(), spacing: Spacing.medium), GridItem(.flexible())], spacing: Spacing.medium) {
				ForEach(dishes.prefix(pairedCount)) { dish in
					DishCard(dish: dish)
				}
			}
			ForEach(dishes.dropFirst(pairedCount)) { dish in
				DishCard(dish: dish, layout: .wide)
			}
		}
		.animation(reduceMotion ? nil : .snappy, value: dishes)
	}

	// MARK: - Course bar

	private static func anchorID(_ course: MenuSection.ID) -> String {
		"course-anchor-\(course)"
	}

	private var showsCourseBar: Bool {
		viewModel.query.isEmpty && viewModel.sections.count > 1
	}

	/// The course whose title has passed under the pinned bar most recently.
	/// The room after the last course lets every course get there.
	private var currentCourse: MenuSection.ID {
		// Measured from the top of the scroll view's safe area.
		let threshold = courseBarHeight + Spacing.large + 1
		let passed = viewModel.sections.filter { (sectionTops[$0.id] ?? .infinity) <= threshold }
		return passed.last?.id ?? viewModel.sections.first?.id ?? ""
	}

	private func courseBar(_ proxy: ScrollViewProxy) -> some View {
		SegmentedBar(
			options: viewModel.sections.map { .init(id: $0.id, title: $0.title) },
			selection: Binding(
				get: { currentCourse },
				set: { course in
					// A point of the target meets the same point of the
					// viewport. The target has no height, so it lands this
					// far down: just under the pinned course bar.
					let anchor = UnitPoint(x: 0.5, y: courseBarHeight / max(viewportHeight, 1))
					withAnimation(reduceMotion ? nil : .smooth) {
						proxy.scrollTo(Self.anchorID(course), anchor: anchor)
					}
				}
			)
		)
		// VoiceOver goes through the courses by their sections: the bar
		// that scrolls to them would only repeat their names. Voice Control,
		// Switch Control and the keyboard still use it.
		.replacedForVoiceOver()
		.padding(.horizontal, Spacing.large)
		.padding(.vertical, Spacing.small)
	}

	// MARK: - Order pill

	/// The order on its way. Out of the way while searching: with the keyboard
	/// up it covers the results.
	private var shownOrder: PlacedOrder? { isSearching ? nil : tracker.activeOrder }

	/// The order on its way, with the way to follow it. At the largest text
	/// sizes it's under the search field: the end of the menu is far.
	private func activeOrderPill(_ active: PlacedOrder) -> some View {
		OrderPill(
			caption: Text(verbatim: active.status.title(for: active.fulfillment)),
			amount: active.readySince?.formatted(.dateTime.hour().minute()) ?? String(localized: "Around \(active.estimatedArrival.formatted(.dateTime.hour().minute()))"),
			actionWidth: 140
		) {
			NavigationLink(value: Route.tracking(active.id)) {
				Text("Track")
			}
			.buttonStyle(.primary)
			.accessibilityLabel(Text("Track your order"))
			.accessibilityInputLabels([Text("Track"), Text("Track your order")])
		}
	}

	// MARK: - Toolbar

	@ToolbarContentBuilder
	private var toolbar: some ToolbarContent {
		// The wordmark belongs to the photo: it leaves with it, and it
		// isn't a button.
		BareToolbarItem(placement: .topBarLeading) {
			LogoBadge()
				.opacity(isHeroUnderBar ? 1 : 0)
				.animation(.easeOut(duration: 0.2), value: isHeroUnderBar)
				// The app's name adds nothing above "Our menu" for VoiceOver.
				.accessibilityHidden(true)
		}
	}
}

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

/// The end of the menu: the lemon from the logo and the restaurant's name,
/// faint, like the last line of a printed menu.
private struct MenuFooter: View {
	var body: some View {
		VStack(spacing: Spacing.medium) {
			Image("LemonMark")
				.resizable()
				.scaledToFit()
				.frame(width: 64)
				.opacity(0.55)
			Text(verbatim: "Little Lemon")
				.font(.sectionTitle)
				.foregroundStyle(Color.inkSecondary)
			Text("Mediterranean · Chicago")
				.eyebrowStyle()
				.accessibilityHidden(true)
		}
		.padding(.top, Spacing.xxxLarge)
		.padding(.bottom, Spacing.xxLarge)
		.accessibilityHidden(true)
	}
}
