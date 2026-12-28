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

This is a demo: no restaurant receives the orders, and no money is taken. See [what's real and what isn't](#whats-real-and-what-isnt).

## Architecture

The app follows MVVM, with a Router and Stores.

<p align="center">
  <a href="docs/architecture-dark.png">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="docs/architecture-dark.png">
      <img src="docs/architecture-light.png" width="100%" alt="Architecture diagram: the App creates the Router, the Stores and the Services. The Router opens the Views, and the Views ask it for the next one. Views reuse the Design system, read and change the Stores and send actions to their ViewModel. The ViewModel asks the Router to navigate, prepares data with the Domain, updates the Stores, caches data in the Local store and asks the Services for data. The Design system loads photos through the Services, which call the Web API over HTTPS. Stores calculate with the Domain, save their data in the Local store and update the Live Activity.">
    </picture>
  </a>
  <br>
  <sub>Full size: <a href="docs/architecture-light.png">light</a> · <a href="docs/architecture-dark.png">dark</a></sub>
</p>

MVVM stands for **Model** (the data), **View** (what the user sees) and **ViewModel** (the logic behind a screen). The **Router** handles the navigation between screens, and the **Stores** hold the data that several screens share.

<details>
<summary><b>Built with</b></summary>

| Part | Name | Used for | From |
| --- | --- | --- | --- |
| Live Activity | [ActivityKit](https://developer.apple.com/documentation/activitykit) | starting and updating the order on the Lock Screen | Apple |
| Live Activity | [WidgetKit](https://developer.apple.com/documentation/widgetkit) | drawing it | Apple |
| Views | [PassKit](https://developer.apple.com/documentation/passkit) | the Apple Pay button | Apple |
| Views | [AuthenticationServices](https://developer.apple.com/documentation/authenticationservices) | Sign in with Apple | Apple |
| Views | [LocalAuthentication](https://developer.apple.com/documentation/localauthentication) | telling Face ID from Touch ID | Apple |
| Router, Design system | [UIKit](https://developer.apple.com/documentation/uikit) | the tabs and controls for VoiceOver | Apple |
| Local store | [Keychain](https://developer.apple.com/documentation/security/keychain-services) | keeping the Apple ID identifier private | Apple |
| Services | [ImageIO](https://developer.apple.com/documentation/imageio) | loading photos at a smaller size | Apple |
| Web API | [Working With Data API](https://github.com/Meta-Mobile-Developer-PC/Working-With-Data-API) | the menu | Meta |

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

### Screens

- **Observation (iOS 17):** Apple's latest way to update SwiftUI screens. A screen redraws when its `@Observable` ViewModel or Store changes.
- **Liquid Glass (iOS 26):** Apple's see-through material, for what floats over the content, e.g. the bar that shows the total.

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
