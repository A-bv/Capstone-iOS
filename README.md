# Little Lemon (iOS)

The iOS app of the Little Lemon capstone, redesigned as **Golden Hour**: order from a Mediterranean restaurant in Chicago, follow the order on the Lock Screen and in the Dynamic Island, and rate it, in English or French. Also built for [web](https://github.com/A-bv/Capstone-react) and [React Native](https://github.com/A-bv/Capstone-react-native).

[![CI](https://github.com/A-bv/Capstone-iOS/actions/workflows/ci.yml/badge.svg)](https://github.com/A-bv/Capstone-iOS/actions/workflows/ci.yml)
![Swift 6.0](https://img.shields.io/badge/Swift-6.0-F05138?logo=swift&logoColor=white)
![iOS 17.2+](https://img.shields.io/badge/iOS-17.2%2B-007AFF?logo=apple&logoColor=white)
![Xcode 26](https://img.shields.io/badge/Xcode-26-147EFB?logo=xcode&logoColor=white)
[![License: MIT](https://img.shields.io/badge/License-MIT-lightgrey)](LICENSE)

<p align="center">
  <img src="Screenshots/menu.png" width="200" alt="The menu: the restaurant's photo with the title Our menu, a search field, the course bar, the first dish cards and the tab bar">
  <img src="Screenshots/dish.png" width="200" alt="A dish: its photo under the bar, a sheet with the course, name, price, calories and description, sauces to add and the Add bar with the price">
  <img src="Screenshots/cart.png" width="200" alt="The order: delivery or pickup, where and when, the items with their extras and steppers, and the total with the Apple Pay button above the tab bar">
  <img src="Screenshots/tracking.png" width="200" alt="Tracking: the time on an olive card and a four-step timeline, each step with its time">
</p>

## Design

The app follows a design made for it: a warm cream ground, the olive and lemon of the logo, Markazi Text for the menu's serif and Karla for the rest, and Liquid Glass for what floats over the content.

<p align="center">
  <img src="docs/design-foundations.png" width="800" alt="The palette, fifteen colors each with its role and contrast ratio, from olive and lemon to the night ground, and the type scale: Markazi Text for display, titles and dish names, Karla for body, secondary text and labels">
</p>
<p align="center">
  <img src="docs/design-materials.png" width="800" alt="The five materials over a photo: control glass, strong glass, panel, pill and solid, each with where it is used, its SwiftUI call and its fallback before iOS 26">
</p>

- **[Mockup canvas](https://claude.ai/artifact/UDSsvgeD9WugZmhENzfdnv):** every screen side by side, from onboarding to the Live Activity, with the decisions written next to them. A few screens have moved on in the app since, such as the dish screen's sauces and extras.
- **[Design system](https://claude.ai/artifact/UDSsvgeD9WugZmhENzfdnv#page-system):** the full boards these two pictures come from, with spacing and radii, the components, motion and haptics, and the app icon.

<p align="center">
  <img src="Screenshots/onboarding.png" width="200" alt="Sign-up: the photo header with Family recipes, delivered, and a sheet asking only for an email and a phone">
  <img src="Screenshots/profile.png" width="200" alt="The profile: the account, its rows for details, addresses, payment methods and orders, the restaurant and the tab bar">
</p>
<p align="center">
  <img src="Screenshots/live-activity.png" width="420" alt="The Dynamic Island, expanded, in French: Commande confirmée, Little Lemon, 2 articles, ready at 12:35, and a four-step progress bar">
</p>

## Features

- **Menu by course.** The restaurant's photo moves at under half the scroll speed, the course bar sticks under the navigation bar and follows the scroll, and search keeps only the courses that match.
- **Dish screen.** The photo runs under the bar and the name moves into it as the sheet rises. The sheet gives a proper description, calories, diet, ingredients and allergens, and offers sauces and extras that add to the price shown on the button.
- **Order and pay.** Delivery or pickup, steppers, a note for the kitchen, a tip for the courier, Apple Pay or the demo card, and a receipt with every fee. A guest is asked for a contact only when paying.
- **Delivery addresses.** Saved addresses to choose from, a new one typed or found from the iPhone's location, and instructions for the courier.
- **Confirmation and tracking.** The arrival time, a timeline that moves on its own, the receipt, help, and cancelling until the kitchen starts.
- **Live Activity.** The order on the Lock Screen and in the Dynamic Island, compact, minimal and expanded.
- **Rating.** One to five lemons, what stood out and a word for the kitchen, once the order is delivered.
- **Profile.** Personal details, addresses, payment methods, past orders to order again, the restaurant, and deleting the account.
- **Sign-up in two fields.** An email and a phone, nothing else; the name is optional and can be added later.
- **English and French**, with grammar agreement for counts ("1 plat", "2 plats").
- **Accessibility.** VoiceOver labels and actions, Dynamic Type to the largest sizes with layouts that change rather than cut text, Reduce Motion, Reduce Transparency, dark mode, and an accessibility audit in every UI test.

## Architecture

MVVM in feature folders. `AppModel` builds the stores and services once and hands them to every screen through the SwiftUI environment. Stores and view models are `@MainActor @Observable`; the rules that need no state, such as pricing, are plain values. Everything that reaches outside the app sits behind a protocol, so tests swap it for a stand-in.

<p align="center">
  <img src="docs/architecture.svg" width="900" alt="Screens read the stores and view models that AppModel owns. Stores call services behind protocols: menu service, menu cache, payment, Live Activity presenter, image pipeline, address finder and DefaultsStore. Services reach UserDefaults, Core Data, the URL cache, the menu feed and MapKit, and ActivityKit, which draws the order in the OrderActivity extension. In tests, each seam has a stand-in.">
</p>

### App

- **Three tabs, one router.** Menu, Order and Profile each have their own navigation stack; the Order tab carries the item count. Screens pushed inside a tab hide the tab bar, so their action bar has the bottom of the screen to itself. A `Router` holds the selected tab and each tab's path, so paying can replace the order with its confirmation and "Order again" in the profile can open the Order tab.
- **Stores.** `AccountStore`, `OrderStore`, `AddressBook`, `OrderTracker` and `FeedbackStore` keep their values on the device through a small `DefaultsStore<Codable>`.
- **View models** where a screen has logic worth testing on its own: the menu's courses and search, checkout (what still blocks payment, then charging, placing and clearing), sign-up and personal details.

### Networking

- **Menu.** `MenuServiceImpl` reads the course's public feed over a `DataSession`, with a 15 second timeout, one retry on a transient error, and decoding that accepts a price as a string or a number.
- **Photos.** An `ImagePipeline` actor keeps photos in memory and on disk, falls back to the saved copy when offline or refused, decodes them at screen size (the feed's are up to 5760 pixels wide) and treats an all-black photo as missing.
- **Location.** `CurrentAddressFinder` asks for location once and turns it into a street and a city with MapKit's reverse geocoding on iOS 26, Core Location's before.

### Persistence

- **Core Data** caches the menu so it opens offline. A store that can't be read is rebuilt, since the menu can be downloaded again.
- **UserDefaults** keeps the account, addresses, orders and ratings, declared in the privacy manifest.

### Live Activity

`OrderTracker` tells an `OrderActivityPresenting` about each step. In the app that's `LiveActivityPresenter`, which starts and updates the ActivityKit activity; the `OrderActivity` widget extension draws it from `OrderActivityAttributes`, a file compiled into both targets with the palette, type and fonts.

### Design system

`Palette`, `Typography`, `Theme` and `Materials` hold the tokens. Glass uses `glassEffect` on iOS 26, a material before, and a solid fill when Reduce Transparency is on. Glass is kept for what floats; text sits on opaque surfaces so its contrast can be measured.

## Project layout

```
Restaurant/
├── Restaurant/              The app
│   ├── App/                 AppModel, Router, RootView, MainStack
│   ├── Features/            Menu, DishDetail, Checkout, Address, Tracking,
│   │                        Rating, Profile, Onboarding, Account, Order, Legal
│   ├── Networking/          MenuService, DataSession, ImagePipeline
│   ├── Persistence/         Core Data cache, DefaultsStore
│   ├── Shared/              Design system, components, models
│   └── Resources/           Fonts
├── OrderActivity/           The Live Activity widget extension
├── RestaurantUITestHost/    The app on a recorded menu, for UI tests
├── RestaurantTests/         Swift Testing and XCTest
└── RestaurantUITests/       XCUITest flows with accessibility audits
scripts/make-icons.swift     Draws the app icons and launch logo from the logo
```

## Getting started

Requires Xcode 26 (the iOS 26 SDK) and an iOS 17.2+ simulator or device. Liquid Glass and the scroll edge effect show on iOS 26; earlier versions get materials.

```bash
git clone https://github.com/A-bv/Capstone-iOS.git
cd Capstone-iOS
open Restaurant/Restaurant.xcodeproj
```

Run the `Restaurant` scheme with **⌘R** and the tests with **⌘U**.

## Tests

- **Swift Testing**, 61 tests: pricing and rounding, the order and the cart with extras, checkout and what blocks it, addresses, tracking and cancelling, the Live Activity calls, ratings, accounts and their migration, personal details, the menu's courses and search, the dish facts and the feed's corrections, and the image pipeline against a stub URL protocol.
- **XCTest**, 18 tests from the first version: decoding, loading, cancellation and the retry.
- **XCUITest**, 5 flows on `RestaurantUITestHost`: sign-up to the profile, a guest's pickup order paid and rated, delivery asking for an address, the offline menu, and a declined payment. The host runs the app's own screens on a recorded menu with bundled photos, order steps a second apart and an instant payment, so no test touches the network. Every flow runs an accessibility audit; the few findings it ignores are documented in the test with the reason and the check made by hand.
- **CI** runs all of it on GitHub Actions, on Xcode 26 and one simulator.

```bash
xcodebuild test -project Restaurant/Restaurant.xcodeproj -scheme Restaurant \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -parallel-testing-enabled NO
```

## What's real and what isn't

This is a capstone with no restaurant behind it, and the app says so where it matters.

- **No server.** Orders aren't sent anywhere, and tracking moves through its steps on a timer. Accounts live on the iPhone only.
- **Payment is simulated.** The Apple Pay button and the demo Visa card lead to a payment service that waits a moment and succeeds; no money moves. A real app would use a payment provider with a merchant account.
- **Example values.** The delivery fee, the 10% tax, the times, the hours and the phone number are examples.
- **The feed's data.** Meta's course API sends a title, a price, one line of text and a photo per dish, and spells the dessert "Lemon Desert" and describes the Grilled Fish as a bruschetta. The app corrects those and adds descriptions, ingredients, calories, allergens and extras from its own catalog (`DishFacts`); calories, allergens and extra prices are examples. Two of the feed's photos are entirely black, so they show a placeholder.

## Credits

Menu and photos from the Meta iOS Developer course's Working With Data API. Typefaces: [Markazi Text](https://fonts.google.com/specimen/Markazi+Text) and [Karla](https://fonts.google.com/specimen/Karla), under the SIL Open Font License.

## License

The code is under the MIT license. See [LICENSE](LICENSE).
