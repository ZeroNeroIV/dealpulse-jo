# DealPulse JO — No-AI Live Jordan Tech & Temu Deals Engine

A 100% deterministic (**zero AI / zero LLM**) live deal scraper, spec scorer, Temu bait-variant vetter, Jordan Feb 2026 landed-cost calculator, and scheduled deal tracker with a **Material Design 3** **Flutter** app for **Web, Android, iOS, and Windows**.

- **Live Web App (GitHub Pages)**: https://zeroneroiv.github.io/dealpulse-jo/
- **Latest Android APK (`arm64-v8a`)**: Download from [GitHub Releases](https://github.com/ZeroNeroIV/dealpulse-jo/releases/latest)

## Features

- **Dual Source Switches**:
  - **Jordan Tech Deals**: Live async scraper querying **25 Jordanian retailers** (19 OpenCart/WooCommerce + 6 Shopify JSON stores including new & used/open-box stock at PC Yard, iService, Alsamman), plus a searchable **149-shop Amman & Irbid physical directory** (`backend/data/amman_irbid_shops.csv`).
  - **Temu Deals**: Faithful no-AI implementation of the `temu-deals` workflow (zero CAPTCHA/anti-bot bypass): canonical Temu search links, deterministic **Pass 1 & Pass 2 bait-variant & teaser-price jump detector**, automatic pack-count & **true unit price** parser, **Jordan Feb 2026 landed-cost math** (`<= 200 JOD CIF`: 0% customs + 16% GST, min 5.00 JOD/parcel), and live cross-comparison against Amman/Irbid stores (`Buy / Compare Locally / Skip`).
- **General Search + Optional Budget**:
  - Search a broad term like `GPU`, `Monitor`, `SSD`, `Laptop`, `Phone`, `PS5`, or an exact model like `RTX 5070` with or without a JOD budget.
  - Deterministic query expansion, hardware spec/tier extraction, accessory/prebuilt filtering, **Best Overall Pick**, and **3 Concrete Alternative Options**.
- **Always Live & Auto-Updating Scheduler**:
  - Tracks deals & price history in SQLite (`backend/data/deals.db`), surfacing **Price Drops** and **New Today** badges.
  - Defaults to **Hourly** (`hourly`), toggleable live between **Hourly**, **Every 6 Hours**, **Daily**, **Weekly**, and **Paused**.
- **Minimal Modern Android APK (`arm64-v8a`)**:
  - Targets modern 64-bit Android devices (`arm64-v8a`, Android 8.0+ / API 26+) with R8 code & resource shrinking, Dart obfuscation + split debug info, icon tree-shaking, compressed native libraries, and `en`/`ar` resource filtering.

## CI, SemVer & Releases

`.github/workflows/ci-release.yml` automatically:
1. Runs Python backend tests (`tests/test_engine.py`, `tests/test_api.py`) and Flutter `dart analyze` + `flutter test`.
2. Computes the next **Semantic Version** (`vMAJOR.MINOR.PATCH`) from Conventional Commits (`feat!:` / `BREAKING CHANGE:` → major, `feat:` → minor, everything else → patch), or uses a pushed `v*.*.*` tag / manual workflow dispatch bump.
3. Builds the minimal `arm64-v8a` release APK + `SHA256SUMS.txt` and publishes it as the **Latest GitHub Release**.
4. Builds and deploys the Flutter Web app to **GitHub Pages**.

### Optional Repository Secrets / Variables
- `vars.API_BASE_URL`: Default backend URL baked into released APKs and GitHub Pages builds (users can also override it anytime inside the app's **Settings** sheet).
- `secrets.ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`: Optional custom release keystore for Android signing.

## Local Quick Start

```powershell
.\run.ps1
```
Then open **http://localhost:8000** (or point the Android APK / GitHub Pages web app's **Settings → Server URL** to your backend address).
