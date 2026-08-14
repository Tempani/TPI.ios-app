# Tempani iOS

Native SwiftUI shopping app for **Tempani**, connected to the same Medusa.js commerce platform as [TPI-webspace](https://github.com/Tempani/TPI-webspace).

```
iOS App  →  Medusa Store / Auth API  →  PostgreSQL (+ Mollie)
                ↑
           WebFront (shared accounts, catalogue, carts, orders)
```

The app never talks to Turso/libSQL or Mollie with private credentials. Catalogue, customers, carts, checkout, and orders all flow through the Medusa API.

## Screenshots

| Home | Shop | Product |
| --- | --- | --- |
| <img src="../docs/screenshots/demo-home.png" width="260" alt="Tempani Home" /> | <img src="../docs/screenshots/demo-shop.png" width="260" alt="Tempani Shop" /> | <img src="../docs/screenshots/demo-product.png" width="260" alt="Tempani Product" /> |

| Basket | Checkout | Account |
| --- | --- | --- |
| <img src="../docs/screenshots/demo-cart.png" width="260" alt="Tempani Basket" /> | <img src="../docs/screenshots/demo-checkout.png" width="260" alt="Tempani Checkout" /> | <img src="../docs/screenshots/demo-account.png" width="260" alt="Tempani Account" /> |

High-fidelity phone mockups (design reference for the SwiftUI UI):

<p>
  <img src="../docs/screenshots/01-home.png" width="160" alt="Home mockup" />
  <img src="../docs/screenshots/02-shop.png" width="160" alt="Shop mockup" />
  <img src="../docs/screenshots/03-product.png" width="160" alt="Product mockup" />
  <img src="../docs/screenshots/04-cart.png" width="160" alt="Cart mockup" />
  <img src="../docs/screenshots/05-checkout.png" width="160" alt="Checkout mockup" />
  <img src="../docs/screenshots/06-account.png" width="160" alt="Account mockup" />
</p>

## Demo video

Interactive UI tour (Home → Shop → Product → Basket → Checkout → Account):

https://github.com/Tempani/TPI.ios-app/raw/cursor/tempani-ios-store-app-8c06/docs/videos/tempani-ios-demo-tour.mp4

Mockup slideshow:

https://github.com/Tempani/TPI.ios-app/raw/cursor/tempani-ios-store-app-8c06/docs/videos/tempani-ios-screens-tour.mp4

Local preview of the interactive phone demo:

```bash
python3 -m http.server 8765 --directory docs/demo
# open http://127.0.0.1:8765/?tour=1
```

## Requirements

- macOS with **Xcode 15+** (Xcode 16 recommended)
- iOS 17.0+ deployment target
- Running Tempani Medusa backend (`TPI-webspace` → `apps/backend`) with a publishable API key

## Open & run

```bash
open Tempani/Tempani.xcodeproj
```

1. Select the **Tempani** scheme and an iPhone simulator.
2. Set your Development Team under Signing & Capabilities if needed.
3. Confirm API settings in `Tempani/Config/Debug.xcconfig` (defaults to `http://127.0.0.1:9000` for Simulator → local Medusa).
4. Build & Run (⌘R).

### Pointing at a remote Medusa

Edit `Tempani/Config/Debug.xcconfig` or `Release.xcconfig`:

```
TEMPANI_API_ENVIRONMENT = staging
TEMPANI_API_BASE_URL = https:/$()/your-medusa-host.example
TEMPANI_PUBLISHABLE_API_KEY = pk_...
```

(`https:/$()/host` is the xcconfig-safe form of `https://host`.)

Or set the same keys in the target Info.plist build settings. **Never** put Turso tokens, Mollie private keys, JWT secrets, or admin `sk_` keys in this repo.

## Architecture

```
Tempani/
  Tempani/
    App/                 # TempaniApp entry + deep links
    Configuration/       # Environments, brand tokens, constants
    Core/
      Networking/        # APIClient (URLSession + async/await)
      Storage/           # Keychain (JWT) + UserDefaults (cart/region)
      Cache/             # Short TTL catalogue cache only
      Errors/            # User-facing APIError mapping
    Models/              # Codable Medusa Store models
    Services/            # Auth, Product, Cart, Checkout, Order, Region
    ViewModels/          # AppStore + feature models (@Observable)
    Views/               # SwiftUI: Home, Shop, Product, Cart, Checkout, Account
    Resources/           # Fonts + Assets
  Config/                # Debug / Release / Shared xcconfig
  TempaniTests/          # Model / error unit tests
  Tempani.xcodeproj
```

### API surface (Medusa v2)

| Area | Routes |
| --- | --- |
| Auth | `POST /auth/customer/emailpass[/register]`, JWT in Keychain |
| Customer | `/store/customers/me`, addresses |
| Catalogue | `/store/products`, `/store/product-categories`, `/store/collections` |
| Cart | `/store/carts`, line items, shipping methods, complete |
| Checkout | shipping options, payment providers, payment collections → Mollie redirect |
| Orders | `/store/orders` |

All `/store/*` calls send `x-publishable-api-key`. Authenticated calls also send `Authorization: Bearer <jwt>`.

### Payments

1. iOS prepares cart (email, address, shipping, promo codes).
2. iOS asks Medusa to initiate a payment session (Mollie provider IDs from the backend).
3. If Mollie returns a checkout URL, the app opens it in `SFSafariViewController`.
4. Mollie returns to `tempani://checkout/payment` (and Universal Links on `tempani.com`).
5. iOS calls `POST /store/carts/{id}/complete` and shows confirmation.

Private Mollie API keys stay on the Medusa server (`MOLLIE_API_KEY`).

Configure the backend redirect for native returns, e.g.:

```bash
MOLLIE_REDIRECT_URL=tempani://checkout/payment
```

(or an HTTPS page that redirects into the app).

### Caching

- Product lists / categories / collections: short in-memory TTL for snappy browsing.
- Product detail, cart, checkout, payment, inventory, and orders always hit the live API.

### Design

Luxury minimalist Tempani look aligned with the WebFront and the supplied mobile references:

- Brand colours: white / warm surface / burgundy accent `#6B1E2A`
- Typography: Cormorant Garamond (display) + Manrope (UI)
- 2-column product grid, category chips, basket toast, premium checkout

## Testing

### Medusa Store API contract (runs on Linux / CI)

Validates the JSON shapes the iOS `Codable` models expect (products, auth token, cart + Mollie redirect, orders):

```bash
python3 docs/demo/test_medusa_contract.py
```

Latest run: **6/6 passed**.

### Xcode unit tests (macOS)

```bash
xcodebuild test \
  -project Tempani/Tempani.xcodeproj \
  -scheme Tempani \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

### Interactive UI demo

```bash
python3 -m http.server 8765 --directory docs/demo
open http://127.0.0.1:8765/?tour=1
```

> **Note:** Full Simulator builds require macOS + Xcode. This Cloud Agent environment is Linux-only; screenshots/video above are captured from the interactive Tempani UI demo that mirrors the SwiftUI screens, plus high-fidelity phone mockups.

## Shared platform checklist

- [ ] Products created in Medusa Admin appear in Shop after pull-to-refresh (no App Store release).
- [ ] Same customer can sign in on WebFront and iOS.
- [ ] Cart / checkout / orders use Medusa; orders show in Account on both clients.
- [ ] Mollie payment return deep-links back into the app.

## Regenerating the Xcode project

If you add Swift files:

```bash
python3 scripts/generate_xcode_project.py
```

Then re-open the project in Xcode.
