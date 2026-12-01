# Custom app icons (In-App Purchase)

Blue Camera is the free app icon. One optional, one-time In-App Purchase unlocks **Lens**, **Black Camera**, and the app icons for the camera catalog, including factory color variants.

- GM1S Orange
- GM1S Blue
- GM1S Brown
- GM1 Silver
- GM1 All Black
- GM1 Orange
- GM1 White
- GM1 Colette Blue
- GX85
- GX85 Silver
- GX80 Brown
- GX9
- GX9 Silver
- G85 / G80
- FZ80 / FZ82
- FZ300
- FZ1000
- GM5
- GM5 Red
- GM5 Green
- GF6
- GF6 White
- GF6 Brown
- GF6 Red
- G6
- G6 Silver
- G6 White
- GX7
- GX7 Silver
- GH4
- GF7
- GF7 Silver
- GF7 Pink
- GF7 Brown
- GF7 White
- G7 / G70
- G7 Silver
- GX8
- GX8 Silver
- GF8
- GF8 Brown
- GF8 Pink
- GF8 Orange
- GF8 Silver
- GF9 / GX800 / GX850
- GF9 Silver
- GF9 Pink
- GF9 Orange
- GX800 Brown
- GH5
- G9
- GH5S
- GF10
- GF10 Orange
- GF10 White
- GX880 Silver/Black
- G90 / G91 / G95 / G95D
- FT5 / TS5
- FT5 Silver
- FT5 Blue
- FT5 Orange
- TZ40 / TZ41 / TZ37 / ZS30 / ZS27
- TZ40 Silver
- TZ40 Red
- TZ40 White
- SZ9
- SZ9 Silver
- SZ9 Pink
- LF1
- LF1 White
- SZ8 Black
- SZ8 Silver
- SZ8 Pink
- SZ8 White
- TZ60 / TZ61 / ZS40
- TZ60 Silver
- TZ55 / TZ56 / ZS35
- TZ55 White
- TZ55 Red
- LX100
- LX100 Silver
- TZ70 / TZ71 / ZS50
- TZ70 Silver
- TZ70 Red
- TZ57 / TZ58 / ZS45
- TZ57 Brown
- TZ57 White
- SZ10
- SZ10 Silver
- SZ10 White
- SZ10 Pink
- FT6 / TS6
- FT6 Blue
- FT6 Red
- FT6 Orange
- FT6 Camouflage
- TZ100 / TZ101 / TZ110 / ZS100 / ZS110
- TZ100 Silver
- TZ100 Red
- TZ80 / TZ81 / ZS60
- TZ80 Silver
- TZ85 White
- FZ2000 / FZ2500
- LX9 / LX10 / LX15
- TZ90 / TZ91 / TZ92 / TZ93 / ZS70
- TZ90 Silver
- TZ200 / TZ200D / TZ202 / TZ202D / TZ220 / TZ220D / ZS200 / ZS200D / ZS220 / ZS220D
- TZ200 Dark Silver
- FT7 / TS7
- FT7 Blue
- FT7 Orange
- LX100M2
- FZ1000M2 / FZ10002
- TZ95 / TZ95D / TZ96 / TZ96D / TZ97 / ZS80 / ZS80D
- TZ95 White
- TZ95 Silver
- TZ99 / ZS99
- TZ99 White
- TZ99 Silver
- TZ300 / ZS300
- TZ300 Gray

The app sells nothing else and has no accounts.

See the [factory-color audit](factory-color-icon-audit.md) for factory references, regional aliases, and the archived artwork review.

## Product

| Field | Value |
|---|---|
| Type | Non-consumable |
| Product ID | `com.web3.gm1sync.customicons` |
| Reference name | Custom app icons |
| Price | USD 0.99 (Apple's price point closest to $1) |
| Display name (en-US) | Custom app icons |
| Description (en-US) | Unlock all app icons and support development. (App Store Connect allows 55 characters.) |
| Family Sharing | Off |

## How the app handles it

- `AppIconStore` (`LumixProbe/AppIconStore.swift`) loads the price, checks `Transaction.currentEntitlements`, buys with `Product.purchase()`, and listens to `Transaction.updates` for Ask to Buy approvals, purchases on other devices, and refunds. A refund locks the icons again.
- **App Icon** shows the price, **Unlock for $0.99**, and **Restore purchase**, which App Review requires for non-consumables. Tapping a locked icon also starts the purchase, then switches to that icon.
- **Already using a custom icon:** someone with Lens or Black Camera set when this version first runs keeps Lens and Black Camera free (`AppIconChoice.wasFreeBefore`). The app decides this once and stores it in `UserDefaults` (`customIconsGrandfathered.v1`). The camera model icons were never free, so everyone needs the purchase for them.
- **Camera list:** in **Cameras that work with this app** (the camera names on the home screen), each camera shows its icons at the left of its row. A row with multiple colors shows a two-column grid. Tapping an icon opens a short offer. **Unlock for $0.99** buys the custom icons and switches to that icon, and someone who already owns them gets **Use as app icon**. `AppIconChoice.cameraModels` names the camera list row for each icon.
- The About note on the home screen ends with the price ("If you like it, you can support development by paying $0.99 to unlock custom app icons :)") and thanks people who bought it. It shows the App Store's localized price, and "$1" only until the App Store has answered.
- Without the product in App Store Connect the price is missing, the unlock button is disabled, and the screen says the App Store isn't offering the icons right now.

## Icon artwork

- **Source**. The original nine icons came from the owner's `Downloads/app icons` folder. The additional 38 came from the ChatGPT icon conversation. Ten had model-named PNGs that matched the batch preview, and the remaining 28 were paired using their numbered gallery order. The generated artwork depicts stylized camera bodies.
- **Corners:** six of them (GX85, GX9, G85, FZ80, FZ300, FZ1000) had rounded corners with black outside, slightly rounder than the corners iOS cuts. Their corners were filled from the neighboring edge colors to give square, full-bleed artwork; iOS rounds icons itself.
- **Preview**. [The original nine icons](custom-app-icons-preview.jpg) are shown with a Home Screen-style mask.
- **Sizes:** each icon is a 1024 × 1024 PNG in its own `.appiconset`, with a 256 × 256 `…IconPreview` image for the picker. The alternate icon names are listed in `project.yml` (`ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES`).
- **Original artwork**. The original nine camera icons show **LUMIX** branding. FZ300 and FZ1000 also show **LEICA** on the lens. The original artwork may raise trademark questions during App Review.

## App Store Connect setup (Account Holder or Admin)

1. **Agreements, Tax, and Banking:** accept the Paid Applications agreement and add bank and tax details. Without it, no In-App Purchase can be sold.
2. **Apps → Retro LUMIX Sync → Monetization → In-App Purchases → +:** create the product with the values above, add the localization, set the price, and add a review screenshot of the **App Icon** screen.
3. **Submission:** a first In-App Purchase must be submitted together with an app version. Add it under **In-App Purchases and Subscriptions** on the 1.1.0 version page before **Add for Review**.
4. **Optional:** enroll in the App Store Small Business Program, so Apple's commission is 15% instead of 30%.

## Testing

- **Simulator:**
  - `xcodebuild` and `simctl` launches use no StoreKit configuration, so the product is missing and the icons stay locked.
  - **Run** from Xcode uses `StoreKit/RetroLUMIXSync.storekit`, which the `GM1Sync` scheme's run action references, for local purchases without an account.
  - The launch argument `-UITestIconPurchase` uses a demo store with a $0.99 price and an instant purchase. `testCustomIconsUnlockWithAPurchase` uses it.
- **Unit tests:** `AppIconStoreTests` covers buying, cancelling, Ask to Buy, failures, restoring, refunds, and keeping icons free for people already using them, with a fake App Store. Apple's `SKTestSession` didn't apply the local configuration under `xcodebuild` on the iOS 27.2 simulator (StoreKit still asked the real App Store), so there is no automated test against StoreKit itself.
- **Device:** once the product exists, TestFlight builds buy it in the sandbox for free. Check buying, **Restore purchase** after deleting and reinstalling the app, and a refund (Settings → App Store → Sandbox Account → Manage) before release.
