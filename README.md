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

The app follows MVVM in layers: each part has one job, and each one can be tested alone.

<p align="center">
  <a href="docs/architecture-light.png">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="docs/blank.png">
      <img src="docs/architecture-light.png" width="100%" alt="Architecture diagram: Navigation and Presentation show the screens, which use Logic. Logic uses Networking and Persistence, and the stores use the system's features. Assets are shipped in the app, and everything runs on Swift, SwiftUI and Xcode.">
    </picture>
  </a>
  <a href="docs/architecture-dark.png">
    <picture>
      <source media="(prefers-color-scheme: light)" srcset="docs/blank.png">
      <img src="docs/architecture-dark.png" width="100%" alt="">
    </picture>
  </a>
</p>

<details>
<summary><b>Vocabulary</b></summary>

- `FILE`: code written for this app. `Name` in a path stands for any feature, e.g. `MenuView.swift`.
- `FOLDER`: a group of the app's files.
- `FRAMEWORK`: Apple's code that the app is built on.
- `CONFIG`: settings that Xcode reads.
- `LANGUAGE`: what the code is written in.

</details>

<details>
<summary><b>Arrows</b></summary>

| From | To | What for |
| --- | --- | --- |
| App | Stores, Services | Builds them once and passes them to every screen through the environment. |
| App | Router | Starts the navigation on the first tab. |
| Router | Screens | Opens the screen for the selected tab and path, e.g. a dish. |
| Screens | Router | Ask for the next screen, e.g. the confirmation after paying. |
| Screens | Components, Design system | Reuse shared pieces and set colours, fonts and spacing, e.g. `Color.brand`. |
| Screens | Assets | Show the pictures and the text in the person's language. |
| Screens | View models | Send what the person does and read what to show, e.g. a search. |
| Screens | Stores | Read and change shared data, e.g. the order. |
| Screens | System features | Show the Apple Pay button or find the current location. |
| Components | Design system | Take their colours and fonts from one place. |
| Design system | Assets | Reads the fonts and colours shipped in the app. |
| View models | Rules | Shape raw data or compute something, e.g. the menu's dishes. |
| View models | Services | Ask for data from a server. |
| View models | Cache | Save what was downloaded, so it opens offline. |
| View models | Stores | Change shared data, e.g. place an order. |
| Stores | Rules | Compute something, e.g. the order's total. |
| Stores | Settings store | Keep their values between launches. |
| Stores | System features | Start and update the Live Activity. |
| Services | Session | Send the request. Tests give them a fake session instead. |

</details>

<details>
<summary><b>Architecture alternatives</b></summary>

| Alternative | What it does | Why not here |
| --- | --- | --- |
| Views only, no view models | Keeps each screen's logic in the view. | The menu and checkout have logic worth testing without the UI. |
| The Composable Architecture | Sends every change through one central function. | It pays off in large teams, and adds a library. |
| VIPER, Clean Architecture | Splits each screen into five or more types. | The app has one server and two simple stores. |
| Coordinators | Moves "which screen comes next" out of the screens. | SwiftUI's `NavigationStack` already takes a list of screens to show. |

</details>

### Workflow

1. **Launch.** The *App* builds the *Stores* and *Services* once, and the *Router* opens the first tab.
2. **Display.** The *Router* opens a *Screen*. The screen builds what you see from *Components*, the *Design system*, e.g. a colour, and *Assets*, e.g. a picture.
3. **Interaction.** When you act, the screen tells its *View model*, e.g. a search, or a *Store*, e.g. adding a dish.
4. **Loading.** The view model asks a *Service*, which fetches the data through the *Session*. A *Rule* turns it into what the screen shows, and the *Cache* keeps it for offline use.
5. **Saving.** *Stores* keep their values in the *Settings store*, e.g. an order, and update the Live Activity through the *System features*.
6. **Next screen.** To move on, the screen asks the *Router*, and the story continues at step 2.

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
