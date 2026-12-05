import PassKit
import SwiftUI

/// The order before it's paid: how it reaches the customer, what's in it,
/// the tip, how to pay and the receipt, with the total and the pay button
/// floating at the bottom.
struct CartView: View {
	@State private var checkout: CheckoutViewModel

	@Environment(OrderStore.self) private var order
	@Environment(AddressBook.self) private var addresses
	@Environment(Router.self) private var router

	@State private var isTitleInBar = false
	@State private var isAskingForContact = false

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
					SegmentedBar(
						options: [
							.init(id: Fulfillment.delivery, title: String(localized: "Delivery"), systemImage: "scooter"),
							.init(id: Fulfillment.pickup, title: String(localized: "Pickup"), systemImage: "bag"),
						],
						selection: $order.fulfillment,
						accessibilityLabel: String(localized: "How you get your order")
					)
					fulfillmentCard
					itemsSection
					if order.fulfillment == .delivery {
						tipSection
					}
					paymentSection
					receipt
				}
			}
			.padding(.horizontal, Spacing.large)
			.padding(.bottom, Spacing.xxLarge)
		}
		.scrollDismissesKeyboard(.interactively)
		.background(GoldenHourBackground())
		.barTitle("Your order", isShown: isTitleInBar)
		.safeAreaInset(edge: .bottom) {
			if !order.isEmpty { payBar.bottomBarBackdrop() }
		}
		.sheet(isPresented: $isAskingForContact) {
			GuestContactSheet { startPayment() }
		}
		.alert(
			"Payment failed",
			isPresented: Binding(get: { checkout.failureMessage != nil }, set: { if !$0 { checkout.failureMessage = nil } })
		) {
			Button("OK", role: .cancel) {}
		} message: {
			Text(checkout.failureMessage ?? "")
		}
		.animation(.snappy, value: order.fulfillment)
		.animation(.snappy, value: order.isEmpty)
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
				Text("Add a dish from the menu to get started.")
					.font(.body17)
					.foregroundStyle(Color.inkSecondary)
			}
			.multilineTextAlignment(.center)
			Button("Browse the menu") { router.tab = .menu }
				.buttonStyle(.primary)
		}
		.frame(maxWidth: .infinity)
		.padding(.top, Spacing.xxxLarge)
	}

	// MARK: - Delivery or pickup

	@ViewBuilder
	private var fulfillmentCard: some View {
		GroupCard {
			switch order.fulfillment {
			case .delivery:
				Button { router.push(.address) } label: {
					if let address = addresses.selected {
						DetailRow(caption: "Deliver to", title: Text(verbatim: address.label), detail: Text(verbatim: address.summary), systemImage: "house.fill", showsChevron: true)
					} else {
						DetailRow(caption: "Deliver to", title: Text("Add a delivery address"), detail: Text("Needed before you pay"), systemImage: "plus", showsChevron: true)
					}
				}
				.buttonStyle(.plain)
				RowDivider()
				DetailRow(caption: "When", title: Text("As soon as possible"), detail: Text("About 30 minutes"), systemImage: "clock.fill", tint: .sage)
			case .pickup:
				DetailRow(caption: "Pick up at", title: Text(verbatim: "Little Lemon, Chicago"), detail: Text("At the counter, under your name"), systemImage: "storefront.fill")
				RowDivider()
				DetailRow(caption: "When", title: Text("As soon as possible"), detail: Text("Ready in about 20 minutes"), systemImage: "clock.fill", tint: .sage)
			}
		}
	}

	// MARK: - Items

	private var itemsSection: some View {
		@Bindable var order = order

		return VStack(alignment: .leading, spacing: Spacing.medium) {
			SectionCaption("Your items")
			GroupCard {
				ForEach(order.lines) { line in
					CartLineRow(line: line)
					RowDivider()
				}
				Button { router.tab = .menu } label: {
					RowLabel(title: "Add more dishes", systemImage: "plus", tint: .brand.opacity(0.12), symbolColor: .brandText, showsChevron: false)
				}
				.buttonStyle(.plain)
			}

			TextField("Note for the kitchen", text: $order.kitchenNote, prompt: Text("Note for the kitchen: allergies, no onions…"), axis: .vertical)
				.lineLimit(1...4)
				.font(.body17)
				.foregroundStyle(Color.ink)
				.padding(.horizontal, Spacing.large + Spacing.xSmall)
				.padding(.vertical, Spacing.medium + 2)
				.background(Color.surface, in: RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous))
				.overlay(RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous).strokeBorder(Color.hairline))
		}
	}

	// MARK: - Tip

	private var tipSection: some View {
		VStack(alignment: .leading, spacing: Spacing.medium) {
			SectionCaption("Tip for your courier")
			HStack(spacing: Spacing.small) {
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
				} else if checkout.blocker == .needsAddress {
					Button("Add an address") { router.push(.address) }
						.buttonStyle(.primary)
				} else if checkout.paymentMethod == .applePay {
					PayWithApplePayButton(.plain, action: startPayment)
						.payWithApplePayButtonStyle(.white)
						.frame(height: 52)
						.clipShape(Capsule())
				} else {
					Button("Pay \(Money.format(order.pricing.total))", action: startPayment)
						.buttonStyle(.primary)
				}
			}
		}
		.sensoryFeedback(.success, trigger: checkout.isPaying) { wasPaying, isPaying in
			wasPaying && !isPaying && checkout.failureMessage == nil
		}
		.sensoryFeedback(.error, trigger: checkout.failureMessage) { _, message in message != nil }
	}

	private func startPayment() {
		if checkout.blocker == .needsContact {
			isAskingForContact = true
			return
		}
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
				Image(systemName: "chevron.right")
					.font(.system(size: 14, weight: .bold))
					.foregroundStyle(Color.inkTertiary)
					.accessibilityHidden(true)
			}
		}
		.padding(Spacing.medium)
		.contentShape(Rectangle())
		.accessibilityElement(children: .combine)
	}
}

/// One dish in the cart, with its line total and a stepper. Taking the last
/// one out removes the dish.
private struct CartLineRow: View {
	let line: OrderLine
	@Environment(OrderStore.self) private var order

	var body: some View {
		HStack(spacing: Spacing.medium) {
			DishPhoto(url: line.dish.imageURL)
				.frame(width: 56, height: 56)
				.clipShape(RoundedRectangle(cornerRadius: CornerRadius.thumbnail, style: .continuous))
				.accessibilityHidden(true)
			VStack(alignment: .leading, spacing: 2) {
				Text(verbatim: line.dish.title)
					.font(.dishName)
					.foregroundStyle(Color.ink)
					.lineLimit(2)
				if let extras = line.extrasSummary {
					Text(verbatim: extras)
						.font(.secondary)
						.foregroundStyle(Color.inkSecondary)
						.fixedSize(horizontal: false, vertical: true)
				}
				Text(Money.format(line.lineTotal))
					.font(.secondaryBold)
					.monospacedDigit()
					.foregroundStyle(Color.inkSecondary)
					.contentTransition(.numericText())
			}
			.frame(maxWidth: .infinity, alignment: .leading)
			.accessibilityElement(children: .combine)
			QuantityStepper(
				name: line.dish.title,
				quantity: line.quantity,
				look: .inline,
				onDecrement: { order.decrement(line.id) },
				onIncrement: { order.increment(line.id) }
			)
		}
		.padding(Spacing.small)
		.sensoryFeedback(.selection, trigger: line.quantity)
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
			.foregroundStyle(isSelected ? Color.white : Color.ink)
			.frame(maxWidth: .infinity, minHeight: 60)
			.background(isSelected ? Color.brand : Color.surface, in: RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous))
			.overlay(RoundedRectangle(cornerRadius: CornerRadius.tile, style: .continuous).strokeBorder(isSelected ? Color.clear : Color.hairline))
		}
		.buttonStyle(.plain)
		.accessibilityLabel(choice == .none ? Text("No tip") : Text("\(title) tip, \(Money.format(amount))"))
		.accessibilityAddTraits(isSelected ? .isSelected : [])
	}

	private var title: String {
		switch choice {
		case .none: String(localized: "None")
		default: (choice.rate as NSDecimalNumber).doubleValue.formatted(.percent)
		}
	}
}
