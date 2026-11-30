import SwiftUI

struct Menu: View {
	@State private var viewModel = MenuViewModel()

	var body: some View {
		NavigationStack {
			VStack(spacing: 0) {
				MenuHeroView()

				MenuBreakdownView(viewModel: viewModel)

				if case .failed(let message) = viewModel.state {
					ContentUnavailableView {
						Label("Menu unavailable", systemImage: "wifi.exclamationmark")
					} description: {
						Text(message)
					} actions: {
						Button("Retry") {
							viewModel.getMenuData()
						}
					}
					.frame(maxHeight: .infinity)
				} else if viewModel.state == .loading && viewModel.filteredDishes.isEmpty {
					ProgressView("Loading menu…")
						.frame(maxHeight: .infinity)
				} else if viewModel.filteredDishes.isEmpty {
					ContentUnavailableView(
						"No dishes found",
						systemImage: "magnifyingglass",
						description: Text("Try a different search or category.")
					)
					.frame(maxHeight: .infinity)
				} else {
					List(viewModel.filteredDishes) { dish in
						NavigationLink(destination: MenuItemDetailView(dish: dish)) {
							MenuRow(dish: dish)
						}
					}
					.listStyle(.plain)
					.animation(.snappy, value: viewModel.filteredDishes.count)
				}
			}
			.searchable(text: $viewModel.searchText, prompt: "Search the menu")
			.onAppear {
				viewModel.getMenuData()
			}
			.onDisappear {
				viewModel.cancelLoading()
			}
			.navigationBarTitleDisplayMode(.inline)
			.toolbar {
				ToolbarItem(placement: .principal) {
					HStack {
						Image("littleLemonBanner")
							.resizable()
							.scaledToFit()
							.frame(maxHeight: 30)
							.accessibilityLabel("Little Lemon")
					}
				}
			}
		}
	}
}

struct MenuRow: View {
	let dish: MenuDish

	private enum Constants {
		static let imageSize: CGFloat = 80
		static let cornerRadius = CornerRadius.small
	}

	var body: some View {
		HStack(spacing: 12) {
			VStack(alignment: .leading, spacing: 4) {
				Text(dish.title)
					.font(.headline)
					.foregroundStyle(.primary)

				if !dish.description.isEmpty {
					Text(dish.description)
						.font(.subheadline)
						.foregroundStyle(.readableSecondary)
						.lineLimit(2)
				}

				Text("$\(dish.price)")
					.font(.subheadline.weight(.semibold))
					.foregroundStyle(Color.darkGreenLittleLemon)
			}

			Spacer(minLength: 8)

			if let url = dish.imageURL {
				AsyncImage(url: url) { phase in
					switch phase {
					case .success(let image):
						image.resizable().aspectRatio(contentMode: .fill)
					case .failure:
						Image(systemName: "photo")
							.foregroundStyle(.readableSecondary)
					case .empty:
						ProgressView()
					@unknown default:
						Color(.systemGray6)
					}
				}
				.frame(width: Constants.imageSize, height: Constants.imageSize)
				.background(Color(.systemGray6))
				.clipShape(RoundedRectangle(cornerRadius: Constants.cornerRadius))
				.accessibilityHidden(true)
			}
		}
		.padding(.vertical, 6)
		.accessibilityElement(children: .combine)
	}
}
