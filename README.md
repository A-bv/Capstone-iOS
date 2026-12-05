# Little Lemon

**Order from a Mediterranean restaurant in Chicago, follow the order on the Lock Screen, and rate it.**

[![CI](https://github.com/A-bv/Capstone-iOS/actions/workflows/ci.yml/badge.svg)](https://github.com/A-bv/Capstone-iOS/actions/workflows/ci.yml)
![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
![iOS 17.2+](https://img.shields.io/badge/iOS-17.2%2B-007AFF?logo=apple&logoColor=white)
![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-8E44AD)
[![License: MIT](https://img.shields.io/badge/License-MIT-lightgrey)](LICENSE)

The iOS app of the Meta iOS Developer capstone, redesigned as **Golden Hour**. Native SwiftUI with no third-party dependencies, in English and French. Also built for [web](https://github.com/A-bv/Capstone-react) and [React Native](https://github.com/A-bv/Capstone-react-native).

<p align="center">
  <a href="Screenshots/menu.png"><img src="Screenshots/menu.png" width="160" alt="The menu: the restaurant's photo with the title Our menu, a search field, the course bar, the first dish cards and the tab bar"></a>
  <a href="Screenshots/dish.png"><img src="Screenshots/dish.png" width="160" alt="A dish: its photo under the bar, a sheet with the course, name, price, calories and description, sauces to add and the Add bar with the price"></a>
  <a href="Screenshots/cart.png"><img src="Screenshots/cart.png" width="160" alt="The order: delivery or pickup, where and when, the items with their extras and steppers, and the total with the Apple Pay button above the tab bar"></a>
  <a href="Screenshots/tracking.png"><img src="Screenshots/tracking.png" width="160" alt="Tracking: the time on an olive card and a four-step timeline, each step with its time"></a>
  <a href="Screenshots/profile.png"><img src="Screenshots/profile.png" width="160" alt="The profile: the account, its rows for details, addresses, payment methods and orders, the restaurant and the tab bar"></a>
</p>

## Features

- Browse the menu by course and search it.
- Open a dish for its ingredients and allergens, and add sauces and extras.
- Order for delivery or pickup, with a note for the kitchen and a tip for the courier.
- Pay with Apple Pay or a demo card. Payment is simulated.
- Save delivery addresses, or find the current one from the iPhone's location.
- Follow the order on a timeline, on the Lock Screen and in the Dynamic Island.
- Rate a delivered order, and order it again from the profile.
- Sign up with only an email and a phone, or browse as a guest.
- Use the app in English or French, in light or dark mode, at any text size.

## Design

The app follows a design made for it: a warm cream ground, the olive and lemon of the logo, Markazi Text for the menu's serif and Karla for the rest, and Liquid Glass only for what floats over the content. The [mockups](https://claude.ai/artifact/UDSsvgeD9WugZmhENzfdnv) show every screen side by side, and the [design system](https://claude.ai/artifact/UDSsvgeD9WugZmhENzfdnv#page-system) the palette, type, components and motion.

<details>
<summary>Palette, type and materials</summary>
<br>
<img src="docs/design-foundations.png" width="100%" alt="The palette, fifteen colors each with its role and contrast ratio, and the type scale: Markazi Text for display, titles and dish names, Karla for body, secondary text and labels">
<img src="docs/design-materials.png" width="100%" alt="The five materials over a photo: control glass, strong glass, panel, pill and solid, each with where it is used, its SwiftUI call and its fallback before iOS 26">
</details>

## Architecture

The app follows MVVM. `AppModel` builds the stores and services once and passes them to the screens through the SwiftUI environment. A screen gets a ViewModel only when it has logic worth testing on its own: the menu, checkout, sign-up and personal details. Everything that reaches outside the app sits behind a protocol, so tests swap it for a stand-in.

<p align="center">
  <a href="docs/architecture.svg"><img src="docs/architecture.svg" width="100%" alt="The App builds AppModel, which passes the stores and services to the screens. The tab bar has Menu, Order and Profile, each with its own NavigationStack. Menu: the menu view sends the search to MenuViewModel and gets its state back, and opens the dish view. MenuViewModel fetches menu items from MenuService, turns them into dishes with MenuTransformer, and saves them to Core Data. MenuService calls the menu feed over HTTPS with URLSession, behind DataSession. Order: the order view pays through the Checkout view model, which charges the payment service and places the order in the stores. The tracking view reads the steps from the stores, which update the Live Activity and save to UserDefaults. Dashed boxes are behind a protocol and replaced in tests."></a>
</p>

### Views

- **Navigation:** each tab has its own `NavigationStack`. A `Router` holds the selected tab and each tab's path, so paying can replace the order with its confirmation, and "Order again" can open the Order tab.
- **Design tokens:** `Palette`, `Typography` and `Theme` hold the colors, type, spacing and radii. Glass uses `glassEffect` on iOS 26, a material before, and a solid fill when Reduce Transparency is on.
- **Accessibility:** VoiceOver labels and actions, Dynamic Type up to the largest sizes with layouts that change rather than cut text, and Reduce Motion.
- **Localization:** a String Catalog holds every string in English and French, with plural agreement ("1 plat", "2 plats").

### Logic

- **Observation:** stores and ViewModels are `@MainActor @Observable`. Rules that need no state, such as pricing, are plain values.
- **Transformer:** the feed sends a title, a price, one line of text and a photo per dish, misspells the dessert and describes the fish as a bruschetta. `MenuTransformer` corrects it and adds descriptions, ingredients, allergens and extras from the app's own catalog.
- **Dependency injection:** `AppModel` takes each service as a protocol. The UI test host builds it with a recorded feed, an instant payment and one-second order steps.

### Networking

- **Menu:** `MenuService` loads the feed with `async/await`, a 15 second timeout and one retry, and accepts a price as a string or a number.
- **Photos:** an `ImagePipeline` actor keeps photos in memory and on disk, shows the saved copy when offline, and decodes them at screen size, since the feed's are up to 5760 pixels wide.
- **Location:** `CurrentAddressFinder` turns the iPhone's location into an address with MapKit on iOS 26, Core Location before.

### Persistence

- **Core Data** caches the menu so it opens offline, and rebuilds a store it can't read.
- **UserDefaults** keeps the account, addresses, orders and ratings through a small `DefaultsStore<Codable>`, declared in the privacy manifest.

### Live Activity

`OrderTracker` reports each step to an `OrderActivityPresenting`. In the app that's `LiveActivityPresenter`, which starts and updates the ActivityKit activity, and the `OrderActivity` widget extension draws it on the Lock Screen and in the Dynamic Island.

<p align="center">
  <img src="Screenshots/live-activity.png" width="320" alt="The Dynamic Island, expanded, in French: Commande confirmée, Little Lemon, 2 articles, ready at 12:35, and a four-step progress bar">
</p>

## Build & run

Requires Xcode 26, and runs on iOS 17.2 or later.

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

- **Swift Testing:** 61 tests for pricing, the order and its extras, checkout, addresses, tracking, ratings, accounts, the menu and the image pipeline.
- **XCTest:** 18 tests from the first version, for decoding, loading and the retry.
- **UI tests:** 5 flows on a test host that runs the app's screens on a recorded menu, so no test touches the network. Each flow runs an accessibility audit.
- **Continuous integration:** GitHub Actions runs all of it on every push and pull request, and retries a failed test up to three times.

## What's real and what isn't

- **No server:** orders aren't sent anywhere, and tracking moves through its steps on a timer.
- **No payment:** Apple Pay and the demo card lead to a service that waits a moment and succeeds.
- **Example values:** the fees, the tax, the hours, the calories and the allergens.

## Credits

Menu and photos from the Meta iOS Developer course's Working With Data API. Typefaces: [Markazi Text](https://fonts.google.com/specimen/Markazi+Text) and [Karla](https://fonts.google.com/specimen/Karla), under the SIL Open Font License.

## License

The code is under the MIT license. See [LICENSE](LICENSE).
