# Little Lemon (iOS)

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
- Use the app in English or French, in light or dark mode.

<p align="center">
  <img src="docs/screenshots/live-activity.png" width="320" alt="The Dynamic Island in French, with the order confirmed and its progress">
</p>

## Interface

- **Golden Hour design:** cream, olive and lemon colors, with the Markazi Text and Karla fonts. See the [mockups](https://claude.ai/artifact/UDSsvgeD9WugZmhENzfdnv), the [design system](https://claude.ai/artifact/UDSsvgeD9WugZmhENzfdnv#page-system), and the [first](docs/wireframe-1.fig) and [second](docs/wireframe-2.fig) Figma wireframes of the first version.
- **Liquid Glass (iOS 26):** Apple's see-through material, used only on what floats over the content.
- **Accessibility (WCAG 2.1 AA):** the app is designed for this standard and self-reviewed against each of its criteria on 24 December 2026. It works with VoiceOver, Voice Control and the largest text size. Main open points:
  - Large titles grow to about 150%, not the 200% the standard asks for.
  - The moving dot on the tracking screen stops only with Reduce Motion.
  - VoiceOver does not announce that a payment is in progress.
  - A phone number or street that is too long gets the message for one that is too short.
  - Leaving the note fields with a keyboard's Tab key was not tested.

<details>
<summary>Mockups, colors, type and materials</summary>
<br>
<img src="docs/design-mockups.jpg" width="100%" alt="Mockups of twelve screens, from the menu to the profile">
<img src="docs/design-foundations.png" width="100%" alt="The colors, each with its role and contrast, and the text styles">
<img src="docs/design-materials.png" width="100%" alt="The five materials, each with where it is used">
</details>

## Architecture

The app follows MVVM (Model, View, ViewModel):

- **Model:** the data.
- **View:** UI elements that show the data and send the user's actions to their ViewModel.
- **ViewModel:** gets the data, holds the screen's state and handles the logic behind its UI elements.
  - e.g. `MenuViewModel` loads the menu, groups the dishes by course and filters them when the user searches.

A screen without logic needs no ViewModel.

On the diagram, the Screens are the Views. Beyond MVVM, the Router picks the screen shown and the Stores hold the data that several screens share.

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
- **Dependency injection:** the Services and the Session are protocols, so a fake can replace each one.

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

## Tests

- **Unit tests:** pricing, orders, checkout, addresses, tracking, ratings, accounts, the menu and photo loading.
- **UI tests:** the main flows on a recorded menu, so no test touches the network. They also check accessibility, landscape and the largest text size.
- **Performance tests:** scrolling in the menu and the order, measured on a real iPhone.
- **CI:** GitHub Actions runs SwiftLint, the unit tests and the UI tests on every push to `main` and every pull request that changes the app.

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
