# Little Lemon

**Order from a Mediterranean restaurant in Chicago, follow the order on the Lock Screen, and rate it.**

[![CI](https://github.com/A-bv/Capstone-iOS/actions/workflows/ci.yml/badge.svg)](https://github.com/A-bv/Capstone-iOS/actions/workflows/ci.yml)
[![UI tests](https://github.com/A-bv/Capstone-iOS/actions/workflows/ui-tests.yml/badge.svg)](https://github.com/A-bv/Capstone-iOS/actions/workflows/ui-tests.yml)
![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
![iOS 17.2+](https://img.shields.io/badge/iOS-17.2%2B-007AFF?logo=apple&logoColor=white)
![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-8E44AD)
[![License: MIT](https://img.shields.io/badge/License-MIT-lightgrey)](LICENSE)

The iOS app of the Meta iOS Developer capstone, redesigned as **Golden Hour**. Native SwiftUI with no third-party dependencies, in English and French. Also built for [web](https://github.com/A-bv/Capstone-react) and [React Native](https://github.com/A-bv/Capstone-react-native).

<p align="center">
  <a href="docs/screenshots/menu.png"><img src="docs/screenshots/menu.png" width="160" alt="The menu: the restaurant's photo with the title Our menu, a search field, the course bar, the first of four starters and the tab bar"></a>
  <a href="docs/screenshots/dish.png"><img src="docs/screenshots/dish.png" width="160" alt="A dish, full screen: its photo, the name and price, a line that makes you want it, its calories, diet and allergens, the sauces and extras to tick, and the Add bar with the price"></a>
  <a href="docs/screenshots/cart.png"><img src="docs/screenshots/cart.png" width="160" alt="The order: a row to add more dishes, the items with their extras to tick and steppers, a note for the kitchen, then delivery or pickup, and the total with the Apple Pay button above the tab bar"></a>
  <a href="docs/screenshots/tracking.png"><img src="docs/screenshots/tracking.png" width="160" alt="Tracking: the pickup time on an olive card, a four-step timeline with each step's time, and buttons to rate the order and get help"></a>
  <a href="docs/screenshots/profile.png"><img src="docs/screenshots/profile.png" width="160" alt="The profile: the account with its name and email, payment methods, order history, the restaurant, the log out button and the tab bar"></a>
</p>

## Features

- Browse the menu by course and search it.
- Open a dish full screen to see it all at a glance: a line on why it's good, calories, diet, allergens, extras, a fact about it and its ingredients.
- Tick sauces and extras on the dish's page or on each dish of the order, and choose delivery or pickup, with a note for the kitchen and a tip for the courier.
- Pay with Apple Pay or a demo card. Payment is simulated.
- Save delivery addresses, each with instructions for the courier.
- Follow the order on a timeline, on the Lock Screen and in the Dynamic Island.
- Rate an order once it's delivered or picked up, and order it again from the profile.
- Sign in with Apple or with an email, or browse as a guest and sign in at payment.
- Use the app in English or French, in light or dark mode, at any text size, and with VoiceOver.

<p align="center">
  <img src="docs/screenshots/live-activity.png" width="320" alt="The Dynamic Island, expanded, in French: Commande confirmée, Little Lemon, 2 articles, ready at 12:35, and a four-step progress bar">
</p>

## Design

The app follows a design made for it: a warm cream ground, the olive and lemon of the logo, Markazi Text for the menu's serif and Karla for the rest, and Liquid Glass only for what floats over the content. The [mockups](https://claude.ai/artifact/UDSsvgeD9WugZmhENzfdnv) show every screen side by side, and the [design system](https://claude.ai/artifact/UDSsvgeD9WugZmhENzfdnv#page-system) the palette, type, components and motion. The first version started from two Figma wireframes: [first](docs/wireframe-1.fig) and [second](docs/wireframe-2.fig).

<img src="docs/design-mockups.jpg" width="100%" alt="The mockups of twelve screens side by side: the menu in light and dark mode, a dish, the order, the delivery address, the confirmation, tracking, the Lock Screen, the rating, sign-up, the profile and the personal details">

<details>
<summary>Palette, type and materials</summary>
<br>
<img src="docs/design-foundations.png" width="100%" alt="The palette, fifteen colors each with its role and contrast ratio, and the type scale: Markazi Text for display, titles and dish names, Karla for body, secondary text and labels">
<img src="docs/design-materials.png" width="100%" alt="The five materials over a photo: control glass, strong glass, panel, pill and solid, each with where it is used, its SwiftUI call and its fallback before iOS 26">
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

- **Unit tests:** Swift Testing covers pricing, the order and its extras, checkout, addresses, tracking, ratings, accounts and sign-in, the menu with its loading and retry, and the image pipeline.
- **UI tests:** they run the app's screens on a recorded menu, so no test touches the network. They check the main flows with an accessibility audit, with the iPhone on its side too, and the order at the largest text size.
- **Continuous integration:** GitHub Actions runs SwiftLint and all these tests on every push to main and every pull request that changes the app. It runs a failed test up to three times, flagging any test that needed a retry with the reason its first try failed.
- **Performance:** UI tests measure the menu and the order scrolling on a real iPhone. Cards and controls inside scrolling pages use opaque surfaces and a lift without blur, which doubled the frame rate on an iPhone 15 Pro, from 42 to 85 fps.

## What's real and what isn't

- **No server:** orders aren't sent anywhere. Tracking moves through its steps on a timer while the app runs, and catches up when it opens. A real app would use push notifications.
- **No sign-in server:** the account stays on the iPhone, and logging out erases it. Any well-formed email is accepted, without checking that it exists.
- **No payment:** Apple Pay and the demo card lead to a service that waits a moment and succeeds.
- **Menu texts:** the menu comes from the course's feed, and the app corrects the names and descriptions of some dishes.
- **Example values:** the fees, the tax, the hours, the calories, the allergens and the prices of the six dishes the app adds to the feed's five.

## Privacy

- **On the iPhone only:** the account (name, email, phone), the addresses, the orders with their notes, and the ratings. There is no analytics and no tracking.
- **Erased by logging out:** all of the above. Deleting the account does the same, and deleting the app also removes the saved menu and photos.
- **Network:** the app only downloads the menu and its photos from GitHub. Sign in with Apple goes through iOS.

## Credits

Menu and photos from the Meta iOS Developer course's Working With Data API. The feed's fish and dessert photos are blank, so those two and the six added dishes use photos from [Unsplash](https://unsplash.com), under the Unsplash License. Typefaces: [Markazi Text](https://fonts.google.com/specimen/Markazi+Text) and [Karla](https://fonts.google.com/specimen/Karla), under the SIL Open Font License.

## Author

Built and maintained by [A-bv](https://github.com/A-bv) · [LinkedIn](https://www.linkedin.com/in/bba4).

## License

The code is under the MIT license. See [LICENSE](LICENSE).
