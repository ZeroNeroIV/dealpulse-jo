# DealPulse JO — 100% Pure Flutter & Dart No-AI Deal Finder

A 100% deterministic (**zero AI / zero backend**) live deal scraper, hardware spec scorer, Temu bait-variant vetter, Jordan Feb 2026 landed-cost calculator, and scheduled deal tracker written entirely in **Dart & Flutter** with **Material Design 3**.

- **Live Web App (GitHub Pages)**: https://zeroneroiv.github.io/dealpulse-jo/
- **Latest Android APK (`arm64-v8a`)**: Download from [GitHub Releases](https://github.com/ZeroNeroIV/dealpulse-jo/releases/latest)

## Features

- **Zero Backend Required**: Everything runs directly on-device in pure Dart & Flutter (`frontend/lib/engine/`).
- **Dual Source Switches**:
  - **Jordan Tech**: Live concurrent Dart scraper querying **25 Jordanian retailers** (19 OpenCart/WooCommerce HTML stores + 6 Shopify JSON stores including new & used/open-box stock), plus a bundled **149-shop Amman & Irbid physical directory** (`frontend/assets/amman_irbid_shops.csv`).
  - **Temu**: Zero-bypass canonical Temu search links + deterministic **Pass 1 & Pass 2 bait-variant & teaser-price jump vetter**, pack-count **true unit price**, **Jordan Feb 2026 landed-cost math** (`<= 200 JOD CIF`: 0% customs + 16% GST, min `5.00 JOD`/parcel), and live local Jordan cross-comparison (`Buy / Compare Locally / Skip`).
- **General Search + Optional Budget**:
  - Search a broad category (`GPU`, `Monitor`, `Laptop`, `SSD`, `Phone`, `PS5`) or exact model with an optional JOD budget.
  - Deterministic query expansion, spec/tier scoring, accessory/prebuilt filtering, **Best Overall Pick**, and **3 Concrete Alternatives**.
- **On-Device Auto-Updating Live Deals**:
  - Stores snapshots and price history locally (`SharedPreferences`), surfacing **Price Drops** and **New Today** badges.
  - Defaults to **Hourly** (`hourly`), toggleable live between **Hourly**, **Every 6 Hours**, **Daily**, **Weekly**, and **Paused**.
- **Minimal Modern Android APK (`arm64-v8a`)**:
  - Targets modern 64-bit Android devices (`arm64-v8a`, Android 8.0+ / API 26+) with R8 code & resource shrinking, Dart obfuscation + split debug info, icon tree-shaking, compressed native `.so` libs, and `en`/`ar` resource filtering.

## Run Locally

```powershell
cd frontend
flutter pub get
flutter run
```
