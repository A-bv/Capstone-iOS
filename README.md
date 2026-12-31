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
  <img src="docs/screenshots/live-activity.png" width="320" alt="The Dynamic Island, with the order confirmed and its progress">
</p>

The app is in English and French. This is a demo: no restaurant receives the orders, and no money is taken. See [what's real and what isn't](#whats-real-and-what-isnt).

## Architecture

MVVM stands for **Model** (the data), **View** (what the user sees) and **ViewModel** (the logic behind a screen). The **Router** handles the navigation between screens, and the **Stores** hold the data that several screens share.

<p align="center">
  <a href="docs/architecture-dark.png">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="docs/architecture-dark.png">
      <img src="docs/architecture-light.png" width="100%" alt="MVVM architecture diagram: the App creates the Router, the Stores and the Services. The Router opens the Views, and the Views ask it for the next one. Views reuse the Design system, read and change the Stores and send actions to their ViewModel. The ViewModel asks the Router to navigate, prepares data with the Domain, updates the Stores, caches data in the Local store and asks the Services for data. The Design system loads photos through the Services, which call the Web API over HTTPS. Stores calculate with the Domain, save their data in the Local store and update the Live Activity.">
    </picture>
  </a>
  <br>
  <sub>Full size: <a href="docs/architecture-light.png">light</a> · <a href="docs/architecture-dark.png">dark</a></sub>
</p>

<details>
<summary><b>Built with</b></summary>

**Library:** imported code the app calls. **Framework:** imported code that calls the app. **External:** a service outside the app.

<table>
  <tr><th>From</th><th>Kind</th><th>Part</th><th>Name</th><th>Used for</th></tr>
  <tr>
    <th rowspan="8">Apple</th>
    <td rowspan="6"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/tags/library-dark.svg"><img src="docs/tags/library-light.svg" alt="Library"></picture></td>
    <td>Live Activity</td>
    <td><a href="https://developer.apple.com/documentation/activitykit">ActivityKit</a></td>
    <td>Puts the order on the Lock Screen and keeps it up to date.</td>
  </tr>
  <tr>
    <td rowspan="3">Views</td>
    <td><a href="https://developer.apple.com/documentation/passkit">PassKit</a></td>
    <td>Shows the Apple Pay button.</td>
  </tr>
  <tr>
    <td><a href="https://developer.apple.com/documentation/authenticationservices">AuthenticationServices</a></td>
    <td>Adds Sign in with Apple.</td>
  </tr>
  <tr>
    <td><a href="https://developer.apple.com/documentation/localauthentication">LocalAuthentication</a></td>
    <td>Tells whether the iPhone has Face ID or Touch ID.</td>
  </tr>
  <tr>
    <td>Services</td>
    <td><a href="https://developer.apple.com/documentation/imageio">ImageIO</a></td>
    <td>Loads photos at a smaller size.</td>
  </tr>
  <tr>
    <td>Local store</td>
    <td><a href="https://developer.apple.com/documentation/security/keychain-services">Keychain</a></td>
    <td>Keeps the Apple ID identifier private.</td>
  </tr>
  <tr>
    <td rowspan="2"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/tags/framework-dark.svg"><img src="docs/tags/framework-light.svg" alt="Framework"></picture></td>
    <td>Live Activity</td>
    <td><a href="https://developer.apple.com/documentation/widgetkit">WidgetKit</a></td>
    <td>Draws the order on the Lock Screen.</td>
  </tr>
  <tr>
    <td>Router, Design system</td>
    <td><a href="https://developer.apple.com/documentation/uikit">UIKit</a></td>
    <td>Provides the tabs and some controls that VoiceOver reads.</td>
  </tr>
  <tr>
    <th>Meta</th>
    <td><picture><source media="(prefers-color-scheme: dark)" srcset="docs/tags/external-dark.svg"><img src="docs/tags/external-light.svg" alt="External"></picture></td>
    <td>Web API</td>
    <td><a href="https://github.com/Meta-Mobile-Developer-PC/Working-With-Data-API">Working With Data API</a></td>
    <td>Provides the menu.</td>
  </tr>
</table>

</details>

<details>
<summary><b>Architecture alternatives</b></summary>

- **MVC:** made for view controllers, which SwiftUI doesn't have.
- **Views without ViewModels:** fewer files, but the logic can't be tested without the screen.
- **MVVM-C:** several Coordinators for the navigation, where one Router is enough.
- **TCA** (The Composable Architecture): one store for the whole app, where a few small ones are enough.
- **VIPER:** five parts for every screen, most of them nearly empty here.
- **Clean Architecture:** an extra layer between the ViewModels and the data, which would mostly pass calls along.

</details>

<details>
<summary><b>Example workflow: placing an order</b></summary>

1. The user adds a dish. The **View** puts it in a **Store**.
2. The cart shows the total, which the **Domain** calculates.
3. The user pays. The **View** tells its **ViewModel**, which runs a simulated payment.
4. The **ViewModel** places the order in a **Store**, which saves it in the **Local store**.
5. The **Store** starts the **Live Activity**. The order appears on the Lock Screen.
6. The **ViewModel** asks the **Router** to show the confirmation.

</details>

## Technical choices

### Live Activity

It shows something in progress on the Lock Screen and in the Dynamic Island, e.g. an order.

- **How:** the app sends the data, and a separate widget draws it.
- **Why:** the user doesn't need to open the app, e.g. to see the arrival time.

### Concurrency

- **`async/await`:** the app stays responsive during a long task, e.g. loading the menu.
- **Actor:** protects data that several tasks use at once, e.g. the saved photos.
- **`@MainActor`:** keeps screen updates on the main thread.
- **Swift 6:** the compiler rejects code where two threads could change the same data at once.

### Dependency injection

An object receives what it needs, instead of creating it.

- **How:** the **App** creates the shared **Stores** and **Services**, then passes them to the **Views** and the **ViewModels**.
- **Why:** the screens share the same data. Thanks to protocols, tests can replace a real service with a fake one.

## Tests

- **Unit tests (Swift Testing):** the rules of the app, e.g. prices, checkout and tracking.
- **UI tests (XCTest):** the main actions, accessibility, landscape and the largest text size. They use a recorded menu, so they never touch the network.
- **Performance tests (XCTest):** scrolling, measured on a real iPhone.
- **CI:** GitHub Actions runs the unit and UI tests when the code changes.

## What's real and what isn't

- **Orders:** each one moves forward on a timer, which stops when you leave the app. The Lock Screen catches up when you come back.
- **Payment:** simulated. The Apple Pay button is Apple's own, but it takes no payment.
- **Sign-in:** Sign in with Apple is real, but no server checks it. Any valid-looking email works too.
- **Menu:** five dishes come from the course, with new descriptions. The app adds six more.
- **Example values:** the fees, taxes, extras, arrival times, opening hours, calories and allergens.

## Accessibility

Meets every [WCAG 2.1 AA](https://www.w3.org/WAI/WCAG21/quickref/) criterion, self-assessed on December 26, 2026.

## Privacy

- **Your data:** it stays on the iPhone. Logging out or deleting the account erases it.
- **Network:** the app only downloads the menu and its photos, apart from Sign in with Apple. It has no tracking.

## Build & run

Requires Xcode 26 or later.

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

Replace `iPhone 17 Pro` with any iPhone simulator listed by `xcrun simctl list devices available`.

## Author

Built and maintained by [A-bv](https://github.com/A-bv) · [LinkedIn](https://www.linkedin.com/in/bba4).

## License

MIT. See [LICENSE](LICENSE). The photos that aren't from the course are from [Unsplash](https://unsplash.com), and the fonts are under the SIL Open Font License.
