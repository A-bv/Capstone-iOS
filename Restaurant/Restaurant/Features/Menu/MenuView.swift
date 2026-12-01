import SwiftUI

/// The home of the app: the restaurant, then its menu by course. The course
/// bar sticks under the navigation bar, follows the scroll, and jumps to a
/// course when tapped.
struct MenuView: View {
	@Bindable var viewModel: MenuViewModel

	@Environment(AccountStore.self) private var accounts
	@Environment(OrderStore.self) private var order
	@Environment(OrderTracker.self) private var tracker

	@State private var topInset: CGFloat = 0
	@State private var viewportHeight: CGFloat = 0
	@State private var contentBottom: CGFloat = .infinity
	@State private var sectionTops: [MenuSection.ID: CGFloat] = [:]
	@FocusState private var isSearching: Bool
	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	@Environment(\.dynamicTypeSize) private var dynamicTypeSize

	/// The course bar's height, so a course scrolled to lands just below it.
	private let courseBarHeight: CGFloat = 72

	var body: some View {
		ScrollViewReader { proxy in
			ScrollView {
				LazyVStack(alignment: .leading, spacing: 0, pinnedViews: [.sectionHeaders]) {
					MenuHero(topInset: topInset, greeting: greeting)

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
				.padding(.bottom, Spacing.xxLarge)
			}
			.scrollDismissesKeyboard(.immediately)
			.refreshable { await viewModel.loadMenu() }
			.onGeometryChange(for: CGSize.self) { proxy in
				CGSize(width: proxy.safeAreaInsets.top, height: proxy.size.height)
			} action: { newValue in
				topInset = newValue.width
				viewportHeight = newValue.height
			}
		}
		.background(GoldenHourBackground())
		.navigationBarTitleDisplayMode(.inline)
		.toolbarBackground(.hidden, for: .navigationBar)
		.toolbar { toolbar }
		.safeAreaInset(edge: .bottom) {
			if !order.isEmpty {
				orderPill
					.transition(.move(edge: .bottom).combined(with: .opacity))
			} else if let active = tracker.activeOrder {
				activeOrderPill(active)
					.transition(.move(edge: .bottom).combined(with: .opacity))
			}
		}
		.animation(reduceMotion ? nil : .snappy, value: order.isEmpty)
		.animation(reduceMotion ? nil : .snappy, value: tracker.activeOrder?.id)
		.onAppear { viewModel.getMenuData() }
		.onDisappear { viewModel.cancelLoading() }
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
				.tint(Color.brand)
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
		.padding(.top, Spacing.xxxLarge)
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

	/// Replaces the tab bar: the order so far, and the way to the cart.
	private var orderPill: some View {
		OrderPill(
			caption: Text("^[\(order.itemCount) item](inflect: true)"),
			amount: Money.format(order.subtotal)
		) {
			NavigationLink(value: Route.cart) {
				Text("View order")
			}
			.buttonStyle(.primary)
			.frame(maxWidth: 200)
		}
	}

	/// With nothing in the cart, the pill follows the order on its way.
	private func activeOrderPill(_ active: PlacedOrder) -> some View {
		OrderPill(
			caption: Text(verbatim: active.status.title(for: active.fulfillment)),
			amount: String(localized: "Around \(active.estimatedArrival.formatted(.dateTime.hour().minute()))")
		) {
			NavigationLink(value: Route.tracking(active.id)) {
				Text("Track")
			}
			.buttonStyle(.primary)
			.frame(maxWidth: 140)
		}
	}

	// MARK: - Toolbar

	@ToolbarContentBuilder
	private var toolbar: some ToolbarContent {
		// The wordmark is dark green, so it sits on the light "strong" glass
		// rather than the bar's own glass, which darkens over the photo.
		if #available(iOS 26.0, *) {
			ToolbarItem(placement: .topBarLeading) { logo }
				.sharedBackgroundVisibility(.hidden)
		} else {
			ToolbarItem(placement: .topBarLeading) { logo }
		}
		ToolbarItem(placement: .topBarTrailing) {
			NavigationLink(value: Route.profile) {
				Avatar(initials: accounts.account?.initials, size: 36)
			}
			.accessibilityLabel(Text("Profile"))
		}
	}

	/// An explicit width: without one, iOS 26 fits a toolbar image into a
	/// square and the wordmark shrinks to a dot. The capsule is opaque cream:
	/// glass darkens over the photo, and the wordmark is dark green.
	private var logo: some View {
		Image("littleLemonBanner")
			.resizable()
			.scaledToFit()
			.frame(width: 112, height: 24)
			.padding(.horizontal, Spacing.medium)
			.padding(.vertical, Spacing.small + 2)
			.background(Color(light: 0xFFFDF8, dark: 0xFFFDF8).opacity(0.94), in: Capsule())
			.overlay(Capsule().strokeBorder(Color.white.opacity(0.6), lineWidth: 1))
			.shadow(color: .black.opacity(0.18), radius: 10, y: 4)
			.accessibilityLabel(Text(verbatim: "Little Lemon"))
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
