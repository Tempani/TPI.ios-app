# TPI.ios-app

Native **Tempani** iOS shopping application (SwiftUI) for the Tempani Medusa.js commerce platform.

## Quick start

```bash
open Tempani/Tempani.xcodeproj
```

Full docs: [Tempani/README.md](Tempani/README.md)

## Screenshots

<p>
  <img src="docs/screenshots/demo-home.png" width="180" alt="Home" />
  <img src="docs/screenshots/demo-shop.png" width="180" alt="Shop" />
  <img src="docs/screenshots/demo-product.png" width="180" alt="Product" />
  <img src="docs/screenshots/demo-cart.png" width="180" alt="Basket" />
  <img src="docs/screenshots/demo-checkout.png" width="180" alt="Checkout" />
  <img src="docs/screenshots/demo-account.png" width="180" alt="Account" />
</p>

## Demo video

[Watch the UI tour (MP4)](docs/videos/tempani-ios-demo-tour.mp4) · [Mockup slideshow](docs/videos/tempani-ios-screens-tour.mp4)

![Tempani screens tour](docs/videos/tempani-ios-screens-tour.gif)

## Architecture

```
Tempani iOS  →  Medusa.js Store API  →  PostgreSQL / Mollie
                      ↑
                 WebFront (shared)
```

## Tests

```bash
# Medusa JSON contract tests (no Xcode required)
python3 docs/demo/test_medusa_contract.py

# Interactive UI demo
python3 -m http.server 8765 --directory docs/demo
```
