import SwiftUI

/// The home of the app: the restaurant, then its menu by course. The course
/// bar sticks under the navigation bar, follows the scroll, and jumps to a
/// course when tapped.
struct MenuView: View {
	@Bindable var viewModel: MenuViewModel

	@Environment(AccountStore.self) private var accounts
	@Environment(OrderTracker.self) private var tracker

	@State private var topInset: CGFloat = 0
	@State private var isHeroUnderBar = true
	@State private var viewportHeight: CGFloat = 0
	@State private var heroViewport: CGFloat = 0
	@State private var contentBottom: CGFloat = .infinity
	@State private var sectionTops: [MenuSection.ID: CGFloat] = [:]
	@FocusState private var isSearching: Bool
	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	@Environment(\.dynamicTypeSize) private var dynamicTypeSize

	/// The course bar's height, so a course scrolled to lands just below it.
	private let courseBarHeight: CGFloat = 72

	/// The bottom inset with the tab bar showing: the bar and the home
	/// indicator.
	private let tabBarInset: CGFloat = 83

	var body: some View {
		ScrollViewReader { proxy in
			ScrollView {
				LazyVStack(alignment: .leading, spacing: 0, pinnedViews: [.sectionHeaders]) {
					MenuHero(topInset: topInset, greeting: greeting, height: heroHeight, isUnderBar: $isHeroUnderBar)

					MenuSearchField(text: $viewModel.searchText, isFocused: $isSearching)
						.padding(.horizontal, Spacing.large)
						.padding(.top, -28)

					Section {
						content
					} header: {
						if showsCourseBar {
							courseBar(proxy)
						}
					}

					// Marks the end of the menu, so the last course counts as
					// current once the menu is scrolled to the bottom.
					Color.clear
						.frame(height: 1)
						.onGeometryChange(for: CGFloat.self) { proxy in
							proxy.frame(in: .scrollView).maxY
						} action: { newValue in
							contentBottom = newValue
						}
				}
				.padding(.bottom, Spacing.xxxLarge)
			}
			.scrollDismissesKeyboard(.immediately)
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
		.safeAreaInset(edge: .bottom) {
			if let active = tracker.activeOrder {
				activeOrderPill(active)
					.bottomBarBackdrop()
					.transition(.move(edge: .bottom).combined(with: .opacity))
			}
		}
		.animation(reduceMotion ? nil : .snappy, value: tracker.activeOrder?.id)
		.onAppear { viewModel.getMenuData() }
		.onDisappear { viewModel.cancelLoading() }
	}

	/// The photo takes what the screen has left once the search field, the
	/// course bar and one row of dishes (382 points at the default text
	/// size) are placed above the tab bar: taller on a tall iPhone, shorter
	/// on a small one.
	private var heroHeight: CGFloat {
		guard heroViewport > 0 else { return 240 }
		// The measured height is the space between the bars already.
		let free = heroViewport - 382 - Spacing.medium
		return min(340, max(200, free))
	}

	// MARK: - Content

	@ViewBuilder
	private var content: some View {
		if case .failed(let message) = viewModel.state, viewModel.dishes.isEmpty {
			ContentUnavailableView {
				Label("Menu unavailable", systemImage: "wifi.exclamationmark")
					.foregroundStyle(Color.ink)
			} description: {
				// The system's secondary grey measures 2.5:1 on the warm ground.
				Text(message)
					.font(.body17)
					.foregroundStyle(Color.inkSecondary)
			} actions: {
				Button("Try again") { viewModel.getMenuData() }
					.buttonStyle(.primary)
			}
			.padding(.top, Spacing.xxxLarge)
		} else if viewModel.dishes.isEmpty {
			ProgressView("Loading the menu…")
				.font(.body17)
				.tint(Color.brandText)
				.frame(maxWidth: .infinity)
				.padding(.top, 80)
		} else if viewModel.sections.isEmpty {
			ContentUnavailableView.search(text: viewModel.searchText)
				.padding(.top, Spacing.xxLarge)
		} else {
			ForEach(viewModel.sections) { section in
				courseSection(section)
			}
		}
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
			.background(alignment: .top) {
				// A scroll target above the title by the course bar's height,
				// so a tapped course lands just below the pinned bar.
				Color.clear
					.frame(height: courseBarHeight)
					.offset(y: -courseBarHeight)
					.id(section.id)
			}

			dishGrid(section.dishes)
		}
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
		.animation(.snappy, value: dishes)
	}

	// MARK: - Course bar

	private var showsCourseBar: Bool {
		viewModel.searchText.isEmpty && viewModel.sections.count > 1
	}

	/// The course whose title has passed under the pinned bar most recently,
	/// or the last course once the menu is scrolled to its end.
	private var currentCourse: MenuSection.ID {
		if contentBottom <= viewportHeight + 1, let last = viewModel.sections.last {
			return last.id
		}
		let threshold = topInset + courseBarHeight + Spacing.large
		let passed = viewModel.sections.filter { (sectionTops[$0.id] ?? .infinity) <= threshold }
		return passed.last?.id ?? viewModel.sections.first?.id ?? ""
	}

	private func courseBar(_ proxy: ScrollViewProxy) -> some View {
		SegmentedBar(
			options: viewModel.sections.map { .init(id: $0.id, title: $0.title) },
			selection: Binding(
				get: { currentCourse },
				set: { course in
					withAnimation(reduceMotion ? nil : .smooth) {
						proxy.scrollTo(course, anchor: .top)
					}
				}
			),
			accessibilityLabel: String(localized: "Courses")
		)
		.padding(.horizontal, Spacing.large)
		.padding(.vertical, Spacing.small)
	}

	// MARK: - Order pill

	/// The order on its way, with the way to follow it.
	private func activeOrderPill(_ active: PlacedOrder) -> some View {
		OrderPill(
			caption: Text(verbatim: active.status.title(for: active.fulfillment)),
			amount: String(localized: "Around \(active.estimatedArrival.formatted(.dateTime.hour().minute()))"),
			actionWidth: 140
		) {
			NavigationLink(value: Route.tracking(active.id)) {
				Text("Track")
			}
			.buttonStyle(.primary)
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
				.accessibilityHidden(!isHeroUnderBar)
		}
	}

	private var greeting: String {
		MenuHero.greeting(for: .now, firstName: accounts.account?.firstName)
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
