# 🛵 Clothing Courier

A Flutter delivery app for the couriers of **Clothing Store** (the shop app is a separate project, `final_project`).
Both apps share the look, the catalog, the prices and the "Buy 5 — Pay for 4" promotion.
A courier signs in, starts a shift, picks an order from the list or the map, accepts it and takes it through every step to the customer. A photo is the proof of delivery, and the app counts the courier's earnings.

> The app's interface is in Russian, like the shop app.

## Screenshots

| Orders | Order | Delivery | Dark theme |
|---|---|---|---|
| ![](docs/screenshots/orders.png) | ![](docs/screenshots/order.png) | ![](docs/screenshots/delivery.png) | ![](docs/screenshots/dark.png) |

| | |
|---|---|
| **API** | [DummyJSON](https://dummyjson.com/docs): `/carts` (orders), `/products` (store catalog), `/users` (customers), `/carts/{id}`, `/users/{id}`, `/auth/login` |
| **State** | Provider (`ChangeNotifier`, `ChangeNotifierProxyProvider`) |
| **Navigation** | GoRouter (`StatefulShellRoute` with bottom tabs, auth redirect, deep links) |
| **Native features** | GPS (`geolocator`), camera (`image_picker`), dialer and Google Maps (`url_launcher`), notifications (`flutter_local_notifications`) |
| **Map** | `flutter_map` + OpenStreetMap tiles (no API key needed) |
| **Storage** | SharedPreferences + `jsonEncode`, flutter_secure_storage for the token |

## Features

- **Sign-in required**: the whole app is behind the courier login (`emilys` / `emilyspass`). The token is stored **encrypted** in Keystore/Keychain
- **Shift**: a courier who is off shift sees no orders and cannot accept any
- **Available orders**: a list or a **map** with a pin per order showing its fee. Sort by *nearest*, *highest fee* or *fewest items*, and **pull to refresh**
- **New order notifications**: while the courier is on shift, new orders keep coming in, each with a system notification (title shows the order number and fee, the body shows distance, items and address). **Tapping it opens the order**, also when the notification launched the app. New orders carry a **New** badge in the list. The permission is asked when the first shift starts (Android 13+), and alerts can be turned off in the Profile
- **Order details**: a route map (pickup → customer), fee, distance, ETA, the customer (**tap to call**), the address (**tap for a route in Google Maps**) and the items with the store's prices and promotion (**tap a product to open it in the shop app**)
- **Accept**: at most **3 active deliveries**. An order taken once disappears from the list
- **Delivery steps**: *Accepted → Picked up → At customer → Delivered*, with the time of every step. The map shows the courier's own GPS position and the route to the current target
- **Proof of delivery**: a camera photo, copied to the app's documents folder. Completing without a photo asks for confirmation
- **Give back**: an accepted order can be released before pickup
- **Earnings**: today, this week, all time, the number of deliveries, distance and average fee, plus the history with photos
- **Per courier**: deliveries belong to the signed-in account and survive a restart
- **Dark/Light theme**: loaded from disk **before `runApp()`**, so there is no flicker
- **Deep link**: `narxoz://courier/order/<id>` opens the order. A signed-out courier signs in first and then lands on it
- Three network states everywhere: **Loading → Success → Error with Retry**

## Connection with the shop app

- **Catalog**: the store sells only clothes, shoes and bags, but DummyJSON carts contain products of every category. `StoreCatalog` loads the same categories as the shop app. A product the store sells stays in the order; any other one is replaced by a store product, always the same for the same id
- **Promotion**: `OrderPromotion` follows the shop's rule: for every 5 units the cheapest one is free
- **Deep link**: tapping a product opens `narxoz://store/product/<id>` in the shop app. If it is not installed, the courier sees a message
- **Not a live link**: orders placed in the shop app do **not** appear here. The shop's checkout does not send the order anywhere, and DummyJSON does not save new carts. That would need a shared server (for example Firebase)

## Delivery zone

DummyJSON gives users random coordinates all over the world, which would make distances meaningless.
So `DeliveryZone` places every order **deterministically** (the same id always gives the same point) 1–9 km from the store's warehouse in Almaty, and gives it an Almaty street address.
The courier fee is `$2.50 + $0.60/km`.
A GPS position more than 50 km away (for example an emulator in California) counts as "outside the delivery zone" and is not drawn.

## Incoming orders and notifications

Real push messages need a server (Firebase Cloud Messaging), and DummyJSON never gets new orders.
So `NewOrderFeed` simulates the store: the app loads 50 carts, shows the first 12 and "receives" the next one **every 40 seconds** while the courier is on shift.
Each arrival is shown as a **local notification**: the same system notification a push would show, posted by the app itself.
The feed runs only for a signed-in courier on shift, including while the app is in the background (not after it has been closed).

## Project structure

```
lib/
├── main.dart                 # loads prefs before runApp(), MultiProvider, MaterialApp.router
├── models/                   # Customer, OrderItem, StoreCatalog, OrderPromotion, DeliveryOrder, Delivery + DeliveryStatus
├── providers/                # auth, theme, shift, alerts, location, orders (API + incoming), deliveries
├── services/                 # ApiService, StorageService, LocationService, PhotoService, NotificationService, Launcher
├── router/                   # GoRouter: auth redirect, tabs, /order/:id, /delivery/:id
├── screens/                  # Login, Orders, OrderDetail, Delivery, Active, History, Profile, MainShell
├── widgets/                  # NewOrderFeed, DeliveryMap, OrderCard, DeliveryTimeline, order sections, state views
└── utils/                    # DeliveryZone (geo + fee), formatting
```

## Run

```bash
flutter pub get
flutter run
flutter test      # models, catalog, promotion, orders feed, deliveries logic, full widget flow incl. notifications
```

On Windows, building with plugins needs **Developer Mode** turned on (`start ms-settings:developers`).
On the emulator, set the location to Almaty (Extended controls → Location, e.g. `43.24, 76.89`) to see yourself on the map.
