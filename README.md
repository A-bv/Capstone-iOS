# Little Lemon (iOS)

**An iOS app that helps you order from a restaurant and follow your order on the Lock Screen.**

[![CI](https://github.com/A-bv/Capstone-iOS/actions/workflows/ci.yml/badge.svg)](https://github.com/A-bv/Capstone-iOS/actions/workflows/ci.yml)
[![UI tests](https://github.com/A-bv/Capstone-iOS/actions/workflows/ui-tests.yml/badge.svg)](https://github.com/A-bv/Capstone-iOS/actions/workflows/ui-tests.yml)
![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
![iOS 17.2+](https://img.shields.io/badge/iOS-17.2%2B-007AFF?logo=apple&logoColor=white)
![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-8E44AD)
[![License: MIT](https://img.shields.io/badge/License-MIT-lightgrey)](LICENSE)

The final project of Meta's iOS Developer course, taken further. Also built for [web](https://github.com/A-bv/Capstone-react) and [React Native](https://github.com/A-bv/Capstone-react-native).

<p align="center">
  <a href="docs/screenshots/menu.png"><img src="docs/screenshots/menu.png" width="160" alt="The menu, with a search field, the courses and the first starter"></a>
  <a href="docs/screenshots/dish.png"><img src="docs/screenshots/dish.png" width="160" alt="A dish, with its photo, price, calories, allergens and extras"></a>
  <a href="docs/screenshots/cart.png"><img src="docs/screenshots/cart.png" width="160" alt="The order, with its dishes, the total and the Apple Pay button"></a>
  <a href="docs/screenshots/tracking.png"><img src="docs/screenshots/tracking.png" width="160" alt="Order tracking, with the pickup time and a four-step timeline"></a>
  <a href="docs/screenshots/profile.png"><img src="docs/screenshots/profile.png" width="160" alt="The profile, with the account, payment methods and order history"></a>
</p>

See also the [design mockups](docs/design-mockups.jpg).

## Features

- **Menu:** find a dish by course or by name, and check its calories and allergens.
- **Order:** add extras, choose delivery or pickup, and leave a tip.
- **Tracking:** see where your order is on the Lock Screen and in the Dynamic Island.
- **Profile:** rate a past order, or order it again in a tap.

<p align="center">
  <img src="docs/screenshots/live-activity.png" width="320" alt="The Dynamic Island in French, with the order confirmed and its progress">
</p>

This is a demo: no restaurant receives the orders, and no money is taken. See [what's real and what isn't](#whats-real-and-what-isnt).

## Architecture

The app follows MVVM (Model, View, ViewModel):

- **Model:** the data.
- **View:** UI elements that show the data and send the user's actions to their ViewModel.
- **ViewModel:** gets the data, holds the screen's state and handles the logic behind its UI elements.
  - e.g. `MenuViewModel` loads the menu, groups the dishes by course and filters them when the user searches.

A screen without logic needs no ViewModel.

On the diagram, the Screens are the Views. The Models are the data the parts pass to each other, so they have no box of their own. Beyond MVVM, the Router picks the screen shown and the Stores hold the data that several screens share.

<p align="center">
  <a href="docs/architecture-dark.png">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="docs/architecture-dark.png">
      <img src="docs/architecture-light.png" width="100%" alt="Architecture diagram: when the app starts, the App creates the Router, the Stores and the Services. The Router opens the Screens, and the Screens ask it for the next one. Screens reuse the Design system, read and change the Stores, compute tips with the Rules, and send actions to their ViewModel. The Design system loads photos through the Services. The ViewModel shapes data with the Rules, updates the Stores, caches data in the Local store and asks the Services for data, which send requests through the Session to the Web API over HTTPS. A Store can compute totals with the Rules or save its data in the Local store.">
    </picture>
  </a>
  <br>
  <sub>Full size: <a href="docs/architecture-light.png">light</a> · <a href="docs/architecture-dark.png">dark</a></sub>
</p>

<details>
<summary><b>Built with</b></summary>

| Role | Kind | Name |
| --- | --- | --- |
| Router | `LIBRARY` | [UIKit](https://developer.apple.com/documentation/uikit), for the tab bar as VoiceOver reads it |
| Screens | `LIBRARY` | [PassKit](https://developer.apple.com/documentation/passkit), for the Apple Pay button; [AuthenticationServices](https://developer.apple.com/documentation/authenticationservices), for Sign in with Apple; [LocalAuthentication](https://developer.apple.com/documentation/localauthentication), for naming Touch ID or Face ID |
| Design system | `LIBRARY` | [UIKit](https://developer.apple.com/documentation/uikit), for the light and dark colors and the control VoiceOver adjusts on the rating and the quantity |
| Stores | `LIBRARY` | [ActivityKit](https://developer.apple.com/documentation/activitykit), for the order's Live Activity; [WidgetKit](https://developer.apple.com/documentation/widgetkit), for drawing it in the `OrderActivity` widget extension |
| Services | `LIBRARY` | [ImageIO](https://developer.apple.com/documentation/imageio), for decoding a photo at a smaller size; [UIKit](https://developer.apple.com/documentation/uikit), for holding the decoded photo |
| Web API | `EXTERNAL` | the menu of Meta's Working With Data API, at `raw.githubusercontent.com` |

</details>

<details>
<summary><b>Architecture alternatives</b></summary>

- **Views without ViewModels** keep the logic in the view. Here the menu, the checkout and two forms have logic to test, so each has a ViewModel.
- **TCA** (The Composable Architecture) sends every change through one shared store. Here the app has no third-party library, so TCA would be the first.
- **VIPER and Clean Architecture** split each screen into five or more parts. Here the data comes from one feed and the device, so most of these parts would be nearly empty.
- **Coordinators** are objects that open each next screen. Here `NavigationStack` opens the screens from the list that the Router holds for each tab.

</details>

### Workflow

- **Menu:** the screen asks its ViewModel, which gets the dishes from a Service, shapes them with a Rule and caches them in the Local store.
- **Order:** when several screens show the same data, a screen changes it in a Store.
  - e.g. the dish screen adds a dish to `OrderStore`, and the cart shows it.
- **Checkout:** the cart asks its ViewModel, which runs the payment, then places the order and empties the cart in the Stores.
- **Navigate:** a screen asks the Router for the next screen.
  - e.g. `router.push(.address)` in the cart.

### Navigation

- **Router:** the app has one so that a screen in one tab can open another tab.
  - e.g. "Order again" in the profile opens the order tab with `router.showOrder()`.
- **`NavigationStack`:** each tab has one, which shows the screens on the Router's list for that tab.

### Logic

- **Observation (iOS 17):** ViewModels and Stores are `@Observable`, so the screens follow their changes.
- **Rules:** they hold no state, so tests call them directly. Stores and Screens use them too.
  - e.g. `OrderPricing` computes the order's totals, and `MenuTransformer` turns the feed's items into the dishes shown.
- **Dependency injection:** the Services and the menu's Session are protocols, so tests can replace them with fakes.

### Networking

- **`async/await`:** the app waits for the Web API without freezing the screen.
- **Timeout:** a stalled request ends with an error.
- **Retry:** a Service can try a failed request again.
  - e.g. `MenuServiceImpl` tries once more after a timeout or a server error.
- **Photo cache:** photos are kept in memory and on disk, so a photo seen once shows offline.
  - e.g. `ImagePipeline`.

### Persistence

- **Core Data:** caches the menu, so the app shows it offline.
- **`UserDefaults`:** some Stores save the user's data in it.
  - e.g. `AccountStore` saves the account. `OrderStore` does not save the cart.

## Tests

- **Unit tests (Swift Testing):** the rules of the app, e.g. prices, checkout and tracking.
- **UI tests (XCTest):** the main actions, accessibility, landscape and the largest text size. They use a recorded menu, so they never touch the network.
- **Performance tests (XCTest):** scrolling, measured on a real iPhone.
- **CI:** GitHub Actions runs the unit and UI tests when the code changes.

## What's real and what isn't

- **Orders:** each one moves forward on a timer, which stops when you leave the app. The Lock Screen catches up when you come back.
- **Payment:** simulated. The Apple Pay button is Apple's own, but it takes no payment.
- **Sign-in:** Sign in with Apple is real, but no server checks it. Any valid-looking email works too.
- **Menu:** some dishes come from the course. The app adds six more and corrects some texts.
- **Example values:** the fees, taxes, extras, arrival times, opening hours, calories and allergens.

## Accessibility

**Grade: 3/3.** Every WCAG 2.1 AA criterion met, self-assessed on December 26, 2026.

## Privacy

- **Your data:** it stays on the iPhone. Logging out or deleting the account erases it.
- **Network:** the app only downloads the menu and its photos, apart from Sign in with Apple. It has no tracking.

## Build & run

Requires Xcode 26.

```sh
git clone https://github.com/A-bv/Capstone-iOS.git
cd Capstone-iOS
open Restaurant/Restaurant.xcodeproj
```

Press **⌘R** to run the **Restaurant** scheme and **⌘U** to run the tests, or from the terminal:

```sh
xcodebuild test -project Restaurant/Restaurant.xcodeproj -scheme Restaurant \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -parallel-testing-enabled NO
```

## Author

Built and maintained by [A-bv](https://github.com/A-bv) · [LinkedIn](https://www.linkedin.com/in/bba4).

## License

MIT. See [LICENSE](LICENSE). The photos that aren't from the course are from [Unsplash](https://unsplash.com), and the fonts are under the SIL Open Font License.
