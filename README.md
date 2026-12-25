# Little Lemon

**Order from a Mediterranean restaurant in Chicago, follow the order on the Lock Screen, and rate it.**

[![CI](https://github.com/A-bv/Capstone-iOS/actions/workflows/ci.yml/badge.svg)](https://github.com/A-bv/Capstone-iOS/actions/workflows/ci.yml)
[![UI tests](https://github.com/A-bv/Capstone-iOS/actions/workflows/ui-tests.yml/badge.svg)](https://github.com/A-bv/Capstone-iOS/actions/workflows/ui-tests.yml)
![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
![iOS 17.2+](https://img.shields.io/badge/iOS-17.2%2B-007AFF?logo=apple&logoColor=white)
![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-8E44AD)
[![License: MIT](https://img.shields.io/badge/License-MIT-lightgrey)](LICENSE)

The iOS app of the Meta iOS Developer capstone, built in SwiftUI with no third-party dependencies. Also built for [web](https://github.com/A-bv/Capstone-react) and [React Native](https://github.com/A-bv/Capstone-react-native).

<p align="center">
  <a href="docs/screenshots/menu.png"><img src="docs/screenshots/menu.png" width="160" alt="The menu, with a search field, the courses and the first starter"></a>
  <a href="docs/screenshots/dish.png"><img src="docs/screenshots/dish.png" width="160" alt="A dish, with its photo, price, calories, allergens and extras"></a>
  <a href="docs/screenshots/cart.png"><img src="docs/screenshots/cart.png" width="160" alt="The order, with its dishes, the total and the Apple Pay button"></a>
  <a href="docs/screenshots/tracking.png"><img src="docs/screenshots/tracking.png" width="160" alt="Order tracking, with the pickup time and a four-step timeline"></a>
  <a href="docs/screenshots/profile.png"><img src="docs/screenshots/profile.png" width="160" alt="The profile, with the account, payment methods and order history"></a>
</p>

## Features

- Browse the menu by course and search it.
- Open a dish to see its calories, diet, allergens and ingredients.
- Add sauces and extras to a dish.
- Choose delivery or pickup, leave a note for the kitchen and tip the courier.
- Pay with Apple Pay or a demo card.
- Save delivery addresses, with instructions for the courier.
- Follow the order on a timeline, on the Lock Screen and in the Dynamic Island.
- Rate an order, and order it again from the profile.
- Sign in with Apple or an email, or browse as a guest and sign in at payment.
- Use the app in English or French, in light or dark mode, at any text size, and with VoiceOver.

<p align="center">
  <img src="docs/screenshots/live-activity.png" width="320" alt="The Dynamic Island in French, with the order confirmed and its progress">
</p>

## Interface

- **Golden Hour design:** cream, olive and lemon colors, with the Markazi Text and Karla fonts. See the [mockups](https://claude.ai/artifact/UDSsvgeD9WugZmhENzfdnv), the [design system](https://claude.ai/artifact/UDSsvgeD9WugZmhENzfdnv#page-system), and the [first](docs/wireframe-1.fig) and [second](docs/wireframe-2.fig) Figma wireframes of the first version.
- **Liquid Glass (iOS 26):** Apple's see-through material, used only on what floats over the content.

<details>
<summary>Mockups, colors, type and materials</summary>
<br>
<img src="docs/design-mockups.jpg" width="100%" alt="Mockups of twelve screens, from the menu to the profile">
<img src="docs/design-foundations.png" width="100%" alt="The colors, each with its role and contrast, and the text styles">
<img src="docs/design-materials.png" width="100%" alt="The five materials, each with where it is used">
</details>

## Architecture

The app follows MVVM (Model, View, ViewModel) with shared Stores. The code has seven layers:

- **Entry** starts the app: the App.
- **Navigation** picks which screen is shown: the Router, an object that remembers the current tab and the screens open in each tab. The app has one so that a screen in one tab can open another tab.
  - e.g. "Order again" in the profile opens the order tab.
- **Presentation** is what the user sees and taps: the Screens, built from the pieces of the Design system.
- **Logic** is the work behind a screen: its ViewModel, and the Rules that shape data or compute values. A ViewModel has no UI code, so tests run it directly. A screen without logic has no ViewModel.
  - e.g. the menu has one, the profile screen has none.
- **Shared state** is the data that several screens share: the Stores.
  - e.g. the order, used by the menu, the cart and the profile.
- **Persistence** saves data on the device: the Local store.
- **Networking** talks to the server: the Services fetch data and photos, and the Session sends their requests. The Web API is the **Server**, outside the app.

In MVVM terms, a Screen is the View, and the Models are the plain data that the layers pass to each other.

<p align="center">
  <a href="docs/architecture-dark.png">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="docs/architecture-dark.png">
      <img src="docs/architecture-light.png" width="100%" alt="Architecture diagram: when the app starts, the App creates the Router, the Stores and the Services. The Router opens the Screens, and the Screens ask it for the next one. Screens reuse the Design system, read and change the Stores, and send actions to their ViewModel. The Design system loads photos through the Services. The ViewModel shapes data with the Rules, updates the Stores, caches data in the Local store and asks the Services for data, which send requests through the Session to the Web API over HTTPS. Some Stores save their data in the Local store.">
    </picture>
  </a>
  <br>
  <sub>Full size: <a href="docs/architecture-light.png">light</a> · <a href="docs/architecture-dark.png">dark</a></sub>
</p>

<details>
<summary><b>Built with</b></summary>

The app uses only Apple's frameworks.

| Role | Kind | Name |
| --- | --- | --- |
| Web API | `EXTERNAL` | the menu of Meta's Working With Data API, at `raw.githubusercontent.com` |
| App | `LIBRARY` | UIKit for the tab bar as VoiceOver reads it |
| Screens | `LIBRARY` | PassKit for the Apple Pay button, AuthenticationServices for the Sign in with Apple button, LocalAuthentication to name Touch ID or Face ID |
| Design system | `LIBRARY` | UIKit for the control VoiceOver adjusts on the rating and the quantity |
| Stores | `LIBRARY` | ActivityKit for the order's Live Activity, drawn by the `OrderActivity` widget extension (WidgetKit) |

</details>

<details>
<summary><b>Architecture alternatives</b></summary>

Why not another architecture:

- **Views only, with no view models** keeps the logic in the view. Here the menu, the checkout and two forms have logic to test, so each has a ViewModel.
- **TCA** (The Composable Architecture) sends every change through one central function. Here it would add a library to an app that has none.
- **VIPER and Clean Architecture** split each screen into five or more types. Here the data comes from one feed and the phone, so most of these types would be nearly empty.
- **Coordinators** decide which screen comes next. Here SwiftUI's `NavigationStack` does it from a list of screens, so the Router holds each tab's list.

</details>

### Workflow

1. **Launch.** The *App* creates the *Router*, the *Stores* and the *Services* once.
2. **Display.** The *Router* opens a *Screen*. The screen uses the styles and pieces of the *Design system*.
   - e.g. a color, a button, a dish photo.
3. **Action.** The screen sends your taps to its *ViewModel*, or to a *Store* when several screens share the result.
   - e.g. a search goes to the ViewModel, and adding a dish goes to the order Store.
4. **Data.** The ViewModel asks a *Service*, which sends the request through the *Session* to the *Web API*. A *Rule* shapes the answer, and the *Local store* keeps a copy for offline use.
   - e.g. `MenuViewModel`, `MenuService` and `MenuTransformer` for the menu.
5. **Saving.** Some Stores save their data in the Local store.
   - e.g. the account and the past orders are saved, the cart is not.
6. **Next screen.** The screen asks the Router for the next one, and the flow starts again at step 2.
   - e.g. `router.push(.address)`.

### Logic

- **Observation:** Stores and ViewModels are `@Observable`, so views update when they change.
- **Rules:** they hold no state, so tests call them directly. Stores and Screens use them too.
  - e.g. `OrderPricing` computes the totals of the order Store, and `MenuTransformer` turns the feed's items into the dishes shown.
- **Dependency injection:** the Services and the Session are protocols, so tests replace them and run with recorded data and no network.

### Networking

- **Requests:** a Service uses `async/await` and a timeout, so a stalled request ends with an error.
  - e.g. the menu Service, which retries once.
- **Cache:** photos are kept in memory and on disk, so a photo seen once shows offline.
- **Simulation:** a Service can answer without the server.
  - e.g. the payment Service, so the checkout works without a payment provider.

### Persistence

- **Core Data** caches the data from the server, so the app shows it offline.
  - e.g. the menu.
- **UserDefaults** keeps what the user entered.
  - e.g. the account, addresses, orders and ratings.

## Build & run

Requires Xcode 26.

```sh
git clone https://github.com/A-bv/Capstone-iOS.git
cd Capstone-iOS
open Restaurant/Restaurant.xcodeproj
```

Run the **Restaurant** scheme with **⌘R**, and the tests with **⌘U** or:

```sh
xcodebuild test -project Restaurant/Restaurant.xcodeproj -scheme Restaurant \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -parallel-testing-enabled NO
```

## Tests

- **Unit tests:** pricing, orders, checkout, addresses, tracking, ratings, accounts, the menu and photo loading.
- **UI tests:** the main flows on a recorded menu, so no test touches the network. They also check accessibility, landscape and the largest text size.
- **Performance tests:** scrolling in the menu and the order, measured on a real iPhone.
- **Continuous integration:** GitHub Actions runs SwiftLint, the unit tests and the UI tests on every push to main and every pull request that changes the app.

## What's real and what isn't

- **Orders:** they aren't sent to a restaurant. Each one moves through its steps on a timer, and catches up when the app opens.
- **Payment:** it is simulated, and no money is taken.
- **Sign-in:** there is no server, so any well-formed email is accepted.
- **Menu:** it comes from the course's feed. The app corrects some names and descriptions, and adds six dishes.
- **Example values:** the fees, tax, opening hours, calories, allergens and the prices of the added dishes.

## Privacy

- **Stored on the iPhone only:** the account, addresses, orders and ratings. Logging out or deleting the account erases them.
- **Network:** apart from Sign in with Apple, the app only downloads the menu and its photos. It has no analytics and no tracking.

## Author

Built and maintained by [A-bv](https://github.com/A-bv) · [LinkedIn](https://www.linkedin.com/in/bba4).

## License

MIT. See [LICENSE](LICENSE). The photos that aren't from the course are from [Unsplash](https://unsplash.com), and the fonts are under the SIL Open Font License.
