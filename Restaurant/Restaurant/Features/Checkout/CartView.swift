import SwiftUI

/// The order before it's paid: what's in it first, each dish with its
/// sauces and extras to tick, then how it reaches the customer, the tip, how
/// to pay and the receipt, with the total and the pay button floating at the
/// bottom.
struct CartView: View {
	@State private var checkout: CheckoutViewModel

	@Environment(OrderStore.self) private var order
	@Environment(AddressStore.self) private var addresses
	@Environment(Router.self) private var router

	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	@Environment(\.dynamicTypeSize) private var dynamicTypeSize
	@Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn

	@State private var isTitleInBar = false
	@FocusState private var isNoteFocused: Bool
	@State private var isSigningIn = false
	@State private var isAddingAddress = false
	@State private var visibleHeight: CGFloat = 0

	init(checkout: CheckoutViewModel) {
		_checkout = State(initialValue: checkout)
	}

	var body: some View {
		@Bindable var order = order

		ScrollView {
			VStack(alignment: .leading, spacing: Spacing.xLarge) {
				ScreenHeader(title: "Your order", isTabRoot: true, isScrolledAway: $isTitleInBar)

				if order.isEmpty {
					emptyState
				} else {
					addMoreDishes
					itemsSection
					fulfillmentSection
					if order.fulfillment == .delivery {
						tipSection
					}
					paymentSection
					CartReceipt()
				}
			}
			.padding(.horizontal, Spacing.large)
			.padding(.bottom, Spacing.xxLarge)
			// What is being paid for can't be changed any more.
			.allowsHitTesting(!checkout.isPaying)
			.endingWithBar {
				if !order.isEmpty { payBar }
			}
			// An empty order centers its message below the title.
			.filling(order.isEmpty ? visibleHeight : 0, alignment: .top)
		}
		.measuredHeight($visibleHeight)
		.scrollDismissesKeyboard(.interactively)
		.background(GoldenHourBackground())
		.barTitle("Your order", isShown: isTitleInBar)
		.bottomBar {
			if !order.isEmpty { payBar }
		}
		.sheet(isPresented: $isSigningIn) {
			SignInSheet()
		}
		.sheet(isPresented: $isAddingAddress) {
			AddressForm { addresses.add($0) }
		}
		.tint(Color.brandText)
		// All in the title, and its button in ink: iOS's gray for a message, and
		// the page's tint on a button, can be too pale to read.
		.alert(
			checkout.failureMessage ?? "",
			isPresented: Binding(get: { checkout.failureMessage != nil }, set: { if !$0 { checkout.failureMessage = nil } })
		) {
			Button("OK", role: .cancel) {}
		}
		.tint(Color.ink)
		.animation(reduceMotion ? nil : .snappy, value: order.fulfillment)
		.animation(reduceMotion ? nil : .snappy, value: order.isEmpty)
	}

	// MARK: - Empty

	private var emptyState: some View {
		VStack(spacing: Spacing.large) {
			Image(systemName: "bag")
				.font(.system(size: 40, weight: .regular))
				.foregroundStyle(Color.brandText)
				.frame(width: 88, height: 88)
				.background(Color.brand.opacity(0.1), in: Circle())
				.accessibilityHidden(true)
			VStack(spacing: Spacing.xSmall) {
				Text("Your order is empty")
					.font(.sectionTitle)
					.foregroundStyle(Color.ink)
					.accessibilityAddTraits(.isHeader)
				Text("Add a dish from the menu to get started.")
					.font(.body17)
					.foregroundStyle(Color.inkSecondary)
			}
			.multilineTextAlignment(.center)
			Button("Browse the menu") { router.tab = .menu }
				.buttonStyle(.primary)
		}
		.voiceOverSection()
		.frame(maxWidth: .infinity, maxHeight: .infinity)
		.padding(.bottom, Spacing.xxxLarge)
	}

	/// The first address goes straight to the form: a list of none has
	/// nothing to choose from.
	private func chooseAddress() {
		if addresses.addresses.isEmpty {
			isAddingAddress = true
		} else {
			router.push(.address)
		}
	}

	// MARK: - Items

	/// On its own above the dishes, so it's found without scrolling past them.
	private var addMoreDishes: some View {
		GroupCard {
			Button { router.tab = .menu } label: {
				RowLabel(title: "Add more dishes", systemImage: "plus", tint: .brand.opacity(0.12), symbolColor: .brandText, showsChevron: false)
			}
			.buttonStyle(.plain)
		}
		.voiceOverSection()
	}

	private var itemsSection: some View {
		@Bindable var order = order

		return VStack(alignment: .leading, spacing: Spacing.medium) {
			SectionCaption("Your items")
				.voiceOverSection()
			ForEach(order.rows, id: \.id) { row in
				GroupCard {
					CartLineRow(line: row.line)
				}
				.voiceOverSection()
			}

			// One line with VoiceOver: vertical swipes stay in a field of
			// several lines, and Return there starts a line, not ends typing.
			TextField("Note for the kitchen", text: $order.kitchenNote, prompt: Text(verbatim: ""), axis: isVoiceOverOn ? .horizontal : .vertical)
				.lineLimit(1...4)
				.submitLabel(isVoiceOverOn ? .done : .return)
				.foregroundStyle(Color.ink)
				.focused($isNoteFocused)
				.leftWithTab($order.kitchenNote, focus: $isNoteFocused)
				.accessibilityLabel(order.kitchenNote.isEmpty ? Text("Note for the kitchen: allergies, no onions…") : Text("Note for the kitchen"))
				.accessibilityInputLabels([Text("Note for the kitchen")])
				.frame(maxWidth: .infinity, alignment: .leading)
				.fieldPlaceholder("Note for the kitchen: allergies, no onions…", isShown: order.kitchenNote.isEmpty)
				.font(.body17)
				.padding(.horizontal, Spacing.large + Spacing.xSmall)
				.padding(.vertical, Spacing.medium + 2)
				.fieldSurface(RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous)) { isNoteFocused = true }
				.voiceOverSection()
		}
	}

	// MARK: - Delivery or pickup

	/// How the order reaches the customer, in one row: where, and when.
	private var fulfillmentSection: some View {
		@Bindable var order = order

		return VStack(alignment: .leading, spacing: Spacing.medium) {
			SectionCaption("Delivery or pickup")
			SegmentedBar(
				options: [
					.init(id: Fulfillment.delivery, title: String(localized: "Delivery"), systemImage: "scooter"),
					.init(id: Fulfillment.pickup, title: String(localized: "Pickup"), systemImage: "bag"),
				],
				selection: $order.fulfillment,
				isFloating: false
			)
			switch order.fulfillment {
			case .delivery:
				// With no address yet, the bar at the bottom asks for one.
				if let address = addresses.selected {
					GroupCard {
						Button { router.push(.address) } label: {
							DetailRow(caption: "Deliver to", title: Text(verbatim: address.summary), detail: Text("As soon as possible · about 30 minutes"), systemImage: "house.fill", showsChevron: true)
						}
						.buttonStyle(.plain)
					}
				}
			case .pickup:
				GroupCard {
					DetailRow(caption: "Pick up at", title: Text(verbatim: "Little Lemon, Chicago"), detail: Text("As soon as possible · about 20 minutes"), systemImage: "storefront.fill")
				}
			}
		}
		.voiceOverSection()
	}

	// MARK: - Tip

	private var tipSection: some View {
		VStack(alignment: .leading, spacing: Spacing.medium) {
			SectionCaption("Tip for your courier")
			// Two by two at accessibility text sizes, so no amount breaks.
			LazyVGrid(
				columns: Array(repeating: GridItem(.flexible(), spacing: Spacing.small), count: dynamicTypeSize.isAccessibilitySize ? 2 : 4),
				spacing: Spacing.small
			) {
				ForEach(TipChoice.allCases) { choice in
					TipChip(
						choice: choice,
						amount: OrderPricing.tipAmount(choice, on: order.subtotal),
						isSelected: order.tip == choice
					) {
						order.tip = choice
					}
				}
			}
		}
		.voiceOverSection()
		.sensoryFeedback(.selection, trigger: order.tip)
		.transition(.opacity.combined(with: .move(edge: .top)))
	}

	// MARK: - Payment

	private var paymentSection: some View {
		VStack(alignment: .leading, spacing: Spacing.medium) {
			SectionCaption("Pay with")
			PaymentMethodList()
		}
		.voiceOverSection()
	}

	// MARK: - Pay bar

	private var payBar: some View {
		CartPayBar(checkout: checkout, onSignIn: { isSigningIn = true }, onAddAddress: chooseAddress, onPay: startPayment)
	}

	private func startPayment() {
		isNoteFocused = false
		VoiceOver.announce(String(localized: "Paying"), after: .zero)
		Task { await checkout.pay() }
	}
}
