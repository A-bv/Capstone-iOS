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
- Open a dish for its description, calories, ingredients and allergens.
- Tick sauces and extras on each dish of the order, and choose delivery or pickup, with a note for the kitchen and a tip for the courier.
- Pay with Apple Pay or a demo card. Payment is simulated.
- Save delivery addresses, each with instructions for the courier.
- Follow the order on a timeline, on the Lock Screen and in the Dynamic Island.
- Rate a delivered order, and order it again from the profile.
- Sign in with Apple or with an email, or browse as a guest and sign in at payment.
- Use the app in English or French, in light or dark mode, at any text size.

<p align="center">
  <img src="Screenshots/live-activity.png" width="320" alt="The Dynamic Island, expanded, in French: Commande confirmée, Little Lemon, 2 articles, ready at 12:35, and a four-step progress bar">
</p>

## Design

The app follows a design made for it: a warm cream ground, the olive and lemon of the logo, Markazi Text for the menu's serif and Karla for the rest, and Liquid Glass only for what floats over the content. The [mockups](https://claude.ai/artifact/UDSsvgeD9WugZmhENzfdnv) show every screen side by side, and the [design system](https://claude.ai/artifact/UDSsvgeD9WugZmhENzfdnv#page-system) the palette, type, components and motion.

<details>
<summary>Palette, type and materials</summary>
<br>
<img src="docs/design-foundations.png" width="100%" alt="The palette, fifteen colors each with its role and contrast ratio, and the type scale: Markazi Text for display, titles and dish names, Karla for body, secondary text and labels">
<img src="docs/design-materials.png" width="100%" alt="The five materials over a photo: control glass, strong glass, panel, pill and solid, each with where it is used, its SwiftUI call and its fallback before iOS 26">
</details>

## Architecture

The app follows MVVM (Model, View, ViewModel) with shared stores. The code has four roles:

- **Models** are plain data, with one kind per layer: `MenuItem` as decoded from the feed, `MenuDish` for the screens, and the Core Data `Dish` in the cache. `MenuTransformer` turns the first into the second.
- **Views** are what the user sees and taps (the Screens and the Design system in the diagram), built with SwiftUI.
- **The ViewModel** holds a screen's logic, like filtering the menu or placing an order, so it can be tested without the UI.
- **Stores** hold what several screens share, e.g. the order, and reach each screen through the SwiftUI environment.

Only four parts of the app get a ViewModel, so their logic is tested without the UI: the menu, the order and checkout, the sign-in form and the details editing. The others, e.g. the profile and the order tracking, read and change the Stores directly.

<p align="center">
  <a href="docs/architecture-dark.png">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="docs/architecture-dark.png">
      <img src="docs/architecture-light.png" width="100%" alt="Architecture diagram: when the app starts, the App creates the Router and the Stores. The Router opens the Screens, and the Screens ask it for the next one. Screens reuse the Design system, read and change the Stores, and send actions to their ViewModel. The Design system loads photos through the Services. The ViewModel shapes the fetched data with the Rules, updates the Stores, caches data in the Local store and asks the Services for data, which send requests through the Session to the Web API over HTTPS. The Stores keep their values in the Local store.">
    </picture>
  </a>
  <br>
  <sub>Full size: <a href="docs/architecture-light.png">light</a> · <a href="docs/architecture-dark.png">dark</a></sub>
</p>

<details>
<summary><b>Built with</b></summary>

Apple's frameworks only, with no third-party library.

| Role | Kind | Name |
| --- | --- | --- |
| Web API | `EXTERNAL` | the menu of Meta's Working With Data API, at `raw.githubusercontent.com` |
| Screens | `LIBRARY` | PassKit for the Apple Pay button, AuthenticationServices for the Sign in with Apple button |
| Stores | `LIBRARY` | ActivityKit for the order's Live Activity, drawn by the `OrderActivity` widget extension (WidgetKit) |

</details>

<details>
<summary><b>Architecture alternatives</b></summary>

Each common alternative for a SwiftUI app solves a problem this app does not have:

- **Views only, with no view models** keeps each screen's logic in the view. Here the menu and the checkout have logic worth testing without the UI, so they get a ViewModel.
- **TCA** (The Composable Architecture) sends every change through one central function. It pays off in large teams. Here it would add a library to an app that has none.
- **VIPER and Clean Architecture** split each screen into five or more types. Here the data comes from one feed and the phone, so the extra types would have little to do.
- **Coordinators** move "which screen comes next" out of the screens. Here SwiftUI's `NavigationStack` already takes a list of screens to show, so the Router only holds the selected tab and each tab's list.

</details>

### Workflow

1. **Launch.** The *App* creates the *Router*, the *Stores* and the *Services* once. Every screen can reach the Router and the Stores, and each Service goes to the ViewModel that needs it.
2. **Display.** The *Router* opens a *Screen*. The screen builds what you see with the styles and pieces of the *Design system*.
   - e.g. a colour, a button, a dish photo.
3. **Action.** When you tap or type, the screen tells its *ViewModel*. If several screens share the result, it tells a *Store* instead.
   - e.g. a search goes to the ViewModel, and adding a dish goes to the order Store.
4. **Data.** The ViewModel asks a *Service*, which sends the request through the *Session* to the *Web API*. A *Rule* shapes the answer for the screen, and the *Local store* keeps a copy for offline use.
   - e.g. `MenuViewModel`, `MenuService` and `MenuTransformer` for the menu.
5. **Saving.** The Stores keep in the Local store what must survive a restart.
   - e.g. the account and the past orders.
6. **Next screen.** The screen asks the Router for the next one, and the flow starts again at step 2.
   - e.g. `router.push(.address)`.

### Logic

- **Observation:** stores and ViewModels are `@MainActor @Observable`, so views follow their changes with no extra code. Rules with no state, such as `OrderPricing`, are plain values that tests call directly. The order Store uses `OrderPricing` for its totals.
- **Transformer:** the feed misspells the dessert and describes the fish as a bruschetta, so `MenuTransformer` replaces each dish's name and description with the app's own (`DishFacts`). The same catalog gives the dish screen its calories, diet, ingredients and allergens, and the order screen each course's sauces and extras.
- **Dependency injection:** `AppModel` takes each service as a protocol, so the UI test host builds the same app with a recorded feed, an instant payment, one-second order steps and no Live Activity.

### Networking

- **Menu:** `MenuService` loads the feed with `async/await` and a 15 second timeout, and retries once on a brief drop, so a stalled request ends with an error instead of an endless spinner. It reads the price as a string or a number, since the feed has sent both.
- **Photos:** the `ImagePipeline` actor keeps photos in memory and on disk and shows the saved copy when offline, so photos already seen still show. It decodes them at 2000 pixels at most, since the feed's are up to 5760 pixels wide, and treats an all-black file as missing.
- **Payment:** `PaymentService` is simulated: it waits and returns a receipt without touching the network, so the checkout works with no payment provider.

### Persistence

- **Core Data** caches the menu, so it opens offline. A store that can't be read is rebuilt, since the menu can be downloaded again.
- **UserDefaults** keeps the account, addresses, orders and ratings through a small `DefaultsStore<Codable>`, declared in the privacy manifest.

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

- **Swift Testing:** 70 tests for pricing, the order and its extras, checkout, addresses, tracking, ratings, accounts and sign-in, the menu and the image pipeline.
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
