import PassKit
import SwiftUI

/// The order before it's paid: what's in it first, each dish with its
/// sauces and extras to tick, then how it reaches the customer, the tip, how
/// to pay and the receipt, with the total and the pay button floating at the
/// bottom.
struct CartView: View {
	@State private var checkout: CheckoutViewModel

	@Environment(OrderStore.self) private var order
	@Environment(AddressBook.self) private var addresses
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
					receipt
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
			SignInSheet {}
		}
		.sheet(isPresented: $isAddingAddress) {
			AddressForm { addresses.add($0) }
		}
		.alert(
			"Payment failed",
			isPresented: Binding(get: { checkout.failureMessage != nil }, set: { if !$0 { checkout.failureMessage = nil } })
		) {
			Button("OK", role: .cancel) {}
		} message: {
			Text(checkout.failureMessage ?? "")
		}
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
			GroupCard {
				ForEach(Array(checkout.paymentMethods.enumerated()), id: \.element) { index, method in
					if index > 0 { RowDivider() }
					if checkout.paymentMethods.count == 1 {
						PaymentMethodRow(method: method, isSelected: true, isOnlyChoice: true)
					} else {
						Button { order.paymentMethod = method } label: {
							PaymentMethodRow(method: method, isSelected: checkout.paymentMethod == method)
						}
						.buttonStyle(.plain)
					}
				}
			}
		}
		.voiceOverSection()
		.sensoryFeedback(.selection, trigger: order.paymentMethod)
	}

	// MARK: - Receipt

	private var receipt: some View {
		let pricing = order.pricing
		let isDelivery = order.fulfillment == .delivery

		return VStack(alignment: .leading, spacing: Spacing.medium) {
			VStack(spacing: Spacing.medium) {
				MenuLine(title: subtotalTitle, price: Money.format(pricing.subtotal))
				if isDelivery {
					MenuLine(title: String(localized: "Delivery fee"), price: Money.format(pricing.deliveryFee))
				}
				MenuLine(title: String(localized: "Taxes"), price: Money.format(pricing.taxes))
				if isDelivery {
					MenuLine(title: String(localized: "Courier tip"), price: Money.format(pricing.tip))
				}
				Rectangle().fill(Color.hairline).frame(height: 1).accessibilityHidden(true)
				MenuLine(title: String(localized: "Total"), price: Money.format(pricing.total), titleFont: .dishName)
					// The section opens on the total, then what it's made of.
					.accessibilitySortPriority(1)
			}
			.padding(Spacing.large)
			.background(Color.surface, in: RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous))
			.overlay(RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous).strokeBorder(Color.hairline))

			Text("The delivery fee, taxes and tip are example values. Payment is simulated in this demo: no money moves.")
				.font(.secondary)
				.foregroundStyle(Color.inkSecondary)
				.fixedSize(horizontal: false, vertical: true)
				.padding(.horizontal, Spacing.xSmall)
		}
		.voiceOverSection()
	}

	private var subtotalTitle: String {
		let items = AttributedString(localized: "^[\(order.itemCount) item](inflect: true)")
		return String(localized: "Subtotal · \(String(items.characters))")
	}

	// MARK: - Pay bar

	private var payBar: some View {
		OrderPill(caption: Text("Total"), amount: Money.format(order.pricing.total), actionWidth: 220) {
			Group {
				if checkout.isPaying {
					ProgressView()
						.tint(Color.lemonInk)
						.frame(maxWidth: .infinity, minHeight: 52)
						.background(Color.lemon, in: Capsule())
						.accessibilityLabel(Text("Paying"))
				} else if checkout.blocker == .needsAccount {
					Button("Sign in") { isSigningIn = true }
						.buttonStyle(.primary)
						// What it's for comes first; Voice Control keeps the title.
						.accessibilityLabel(Text("Order, sign in"))
						.accessibilityInputLabels([Text("Sign in")])
				} else if checkout.blocker == .needsAddress {
					Button("Add an address") { chooseAddress() }
						.buttonStyle(.primary)
						.accessibilityLabel(Text("Order, add an address"))
						.accessibilityInputLabels([Text("Add an address")])
				} else if checkout.paymentMethod == .applePay {
					PayWithApplePayButton(.plain, action: startPayment)
						.payWithApplePayButtonStyle(.white)
						.frame(height: dynamicTypeSize.putsBarsInPage ? 80 : 52)
						.clipShape(Capsule())
						// PassKit's button is a UIKit view: faded in when
						// pickup replaces "Add an address", it stayed invisible.
						.transition(.identity)
				} else {
					Button("Pay \(Money.format(order.pricing.total))", action: startPayment)
						.buttonStyle(.primary)
						.accessibilityInputLabels([Text("Pay"), Text("Pay \(Money.format(order.pricing.total))")])
				}
			}
		}
		.sensoryFeedback(.success, trigger: checkout.isPaying) { wasPaying, isPaying in
			wasPaying && !isPaying && checkout.failureMessage == nil
		}
		.sensoryFeedback(.error, trigger: checkout.failureMessage) { _, message in message != nil }
	}

	private func startPayment() {
		isNoteFocused = false
		Task { await checkout.pay() }
	}
}

// MARK: - Pieces

/// A small uppercase caption above a group, like "YOUR ITEMS".
struct SectionCaption: View {
	let text: LocalizedStringKey

	init(_ text: LocalizedStringKey) {
		self.text = text
	}

	var body: some View {
		Text(text)
			.eyebrowStyle()
			.fixedSize(horizontal: false, vertical: true)
			.padding(.horizontal, Spacing.xSmall)
			.spokenAsWritten(text)
			.accessibilityAddTraits(.isHeader)
	}
}

/// A row that states a fact with a caption above it: "DELIVER TO / Home /
/// 742 Lemon Grove Ave".
private struct DetailRow: View {
	let caption: LocalizedStringKey
	let title: Text
	let detail: Text
	let systemImage: String
	var tint: Color = .brand
	var showsChevron = false

	var body: some View {
		HStack(spacing: Spacing.medium) {
			IconTile(systemName: systemImage, tint: tint)
			VStack(alignment: .leading, spacing: 2) {
				Text(caption)
					.eyebrowStyle()
				title
					.font(.body17Semibold)
					.foregroundStyle(Color.ink)
				detail
					.font(.secondary)
					.foregroundStyle(Color.inkSecondary)
			}
			.frame(maxWidth: .infinity, alignment: .leading)
			if showsChevron {
				DisclosureChevron()
			}
		}
		.padding(Spacing.medium)
		.contentShape(Rectangle())
		.accessibilityElement(children: .combine)
		.accessibilityInputLabels([title])
	}
}

/// One dish in the cart, with its line total and a stepper, then the
/// sauces and extras of its course to tick. Taking the last one out removes
/// the dish.
private struct CartLineRow: View {
	let line: OrderLine
	@Environment(OrderStore.self) private var order
	@Environment(\.dynamicTypeSize) private var dynamicTypeSize

	private var options: [DishExtra] {
		let all = DishExtra.options(forCategory: line.dish.category)
		return all.filter { $0.kind == .sauce } + all.filter { $0.kind == .extra }
	}

	var body: some View {
		VStack(alignment: .leading, spacing: Spacing.small) {
			// At accessibility text sizes the stepper goes under the dish, so
			// the name keeps the row's width.
			let layout = dynamicTypeSize.isAccessibilitySize
				? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.small))
				: AnyLayout(HStackLayout(spacing: Spacing.medium))
			layout {
				HStack(spacing: Spacing.medium) {
					DishPhoto(url: line.dish.imageURL)
						.frame(width: 56, height: 56)
						.clipShape(RoundedRectangle(cornerRadius: CornerRadius.thumbnail, style: .continuous))
						.accessibilityHidden(true)
					VStack(alignment: .leading, spacing: 2) {
						Text(verbatim: line.dish.title)
							.font(.dishName)
							.foregroundStyle(Color.ink)
							.lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
						Text(Money.format(line.lineTotal))
							.font(.secondaryBold)
							.monospacedDigit()
							.foregroundStyle(Color.inkSecondary)
							.contentTransition(.numericText())
					}
					.frame(maxWidth: .infinity, alignment: .leading)
				}
				QuantityStepper(
					name: line.dish.title,
					quantity: line.quantity,
					unitPrice: line.unitPrice,
					look: .inline,
					onDecrement: { order.decrement(line.id) },
					onIncrement: { order.increment(line.id) }
				)
			}
			.padding(Spacing.small)
			// One element for the whole row with VoiceOver: the name and price
			// beside the stepper would only be read twice.
			.replacedForVoiceOver {
				AdjustableControl.quantity(of: line.dish.title, line.quantity, unitPrice: line.unitPrice, minimum: 0) { quantity in
					quantity > line.quantity ? order.increment(line.id) : order.decrement(line.id)
				}
			}

			if !options.isEmpty {
				VStack(spacing: 0) {
					ForEach(options) { extra in
						Rectangle()
							.fill(Color.hairline)
							.frame(height: 1)
							.padding(.horizontal, Spacing.medium)
							.accessibilityHidden(true)
						ExtraOptionRow(extra: extra, isOn: line.extras.contains { $0.id == extra.id }) {
							withAnimation(.snappy) { order.toggleExtra(extra, in: line.id) }
						}
					}
				}
			}
		}
		.sensoryFeedback(.selection, trigger: line.quantity)
		.sensoryFeedback(.selection, trigger: line.extras)
	}
}

/// A sauce or an extra for one dish of the order, with its price and a check.
private struct ExtraOptionRow: View {
	let extra: DishExtra
	let isOn: Bool
	let toggle: () -> Void
	@Environment(\.dynamicTypeSize) private var dynamicTypeSize

	var body: some View {
		Button(action: toggle) {
			HStack(spacing: Spacing.medium) {
				// At accessibility text sizes the price goes under the name, so
				// neither breaks mid-word.
				let layout = dynamicTypeSize.isAccessibilitySize
					? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
					: AnyLayout(HStackLayout(spacing: Spacing.medium))
				layout {
					Text(verbatim: extra.name)
						.font(.body17)
						.foregroundStyle(Color.ink)
						.frame(maxWidth: .infinity, alignment: .leading)
					Text(extra.price == 0 ? String(localized: "Free") : "+\(Money.format(extra.price))")
						.font(.secondaryBold)
						.monospacedDigit()
						.foregroundStyle(Color.inkSecondary)
						.fixedSize()
				}
				Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
					.font(.title2)
					.foregroundStyle(isOn ? Color.brandText : Color.inkTertiary)
					.contentTransition(.symbolEffect(.replace))
			}
			.padding(.horizontal, Spacing.medium)
			.frame(minHeight: Metrics.minimumTapTarget + 4)
			.contentShape(Rectangle())
		}
		.buttonStyle(.plain)
		.accessibilityElement(children: .combine)
		.accessibilityInputLabels([Text(verbatim: extra.name)])
		.accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
	}
}

/// A tip choice with what it adds, like "15% / $3.00".
private struct TipChip: View {
	let choice: TipChoice
	let amount: Decimal
	let isSelected: Bool
	let action: () -> Void

	var body: some View {
		Button(action: action) {
			VStack(spacing: 2) {
				Text(title)
					.font(.body17Bold)
				// Left out for "None" rather than faded out: invisible text
				// still counts, and fails the contrast audit.
				if choice != .none {
					Text(Money.format(amount))
						.font(.secondary)
						.monospacedDigit()
				}
			}
			.lineLimit(1)
			.minimumScaleFactor(0.7)
			.padding(.horizontal, Spacing.xSmall)
			.foregroundStyle(isSelected ? Color.white : Color.ink)
			.frame(maxWidth: .infinity, minHeight: 60)
			.background(isSelected ? Color.brand : Color.surface, in: RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous))
			.overlay(RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous).strokeBorder(isSelected ? Color.clear : Color.hairline))
		}
		.buttonStyle(.plain)
		.accessibilityLabel(choice == .none ? Text("None, no tip") : Text("\(title), \(Money.format(amount)), tip"))
		// Voice Control also takes the name on the button.
		.accessibilityInputLabels([Text(verbatim: title), choice == .none ? Text("None, no tip") : Text("\(title), \(Money.format(amount)), tip")])
		.accessibilityAddTraits(isSelected ? .isSelected : [])
	}

	private var title: String {
		switch choice {
		case .none: String(localized: "None")
		default: (choice.rate as NSDecimalNumber).doubleValue.formatted(.percent)
		}
	}
}
