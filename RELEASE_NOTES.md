![Freedium v1.5.0 update banner](https://raw.githubusercontent.com/birmehto/Freedium/main/screenshots/release_v1.5.0.jpg)

## ✨ What's New in v1.5.0

- **🌐 In-app browser** — links inside articles now open smoothly right inside Freedium (with redirect unwrapping, back/forward controls, copy link, and open-in-browser).
- **🖼️ Article thumbnails in Library** — saved stories display a crisp left-side cover image (including automatic fallback from cached HTML for older favorites) plus a quiet offline-ready checkmark.
- **✨ Editorial loading shimmer** — replaces the plain spinner with a calm dark/light article skeleton while pages load (respects reduced motion).
- **🎨 Redesigned Reader Appearance sheet** — one grouped card with pure circular theme swatches (System split, distinct Dark vs OLED rims), circular `Aa` typeface badges, a live-scaling preview in Settings, and a compact overlay inside the reader so you watch the real article change live.
- **📊 Reading progress bar** — subtle 2 px scroll-progress bar at the top of every article.
- **📄 Dedicated Licenses & Credits page** — replaces the popup dialog with a clean full page and links to Flutter's package license browser.
- **🔁 Updated mirror catalog** — replaced the retired backup mirror with **Scribe** (`scribe.rawbit.ninja`).

## 🛠 Under the hood

- Faster startup (parallelized service init, non-blocking cache recount) and smoother reader styling (one-shot lazy image promotion, code-block copy button spacing, cached contrast lookups, duplicate `onPageFinished` guard).
- Optimized `ArticleCacheStore` (SQL byte-length tracking instead of loading multi-MB bodies into RAM, multi-batch eviction) and in-memory metadata cache in `LibraryStore`.
- Cleaner Riverpod architecture: split core controllers by single responsibility, added memoized `filteredFavoritesProvider`, shared `ExternalLauncher` & `configureSafeWebView`, and introduced `AppSpacing` for consistent layout spacing.
- Removed the redundant save/remove snackbar in the reader (the pulsing heart gives instant feedback) and fixed `ShareIntentService` rejecting non-Medium URLs and bare homepages.
- Pinned `.flutter-version` to `3.50.3` with a guard in `scripts/release.sh` for reproducible F-Droid builds.
- Verified with `scripts/check_foss.sh`, `dart format`, `flutter analyze` (0 issues), and `flutter test` (`404/404` passing).

## 📥 Installation

- **Google Play:** Install and receive automatic updates from [Google Play](https://play.google.com/store/apps/details?id=com.bir.freedium).
- **Direct APK:** Download `Freedium-v1.5.0-universal.apk` (or your device's architecture APK such as `arm64-v8a`) directly from the release assets below.
- **F-Droid:** Freedium is built from source by F-Droid, which signs its own copy — install through F-Droid rather than replacing it with an APK from here.

## 🧩 About these builds

Every APK attached to this release is a FOSS build: no Google Play services, no Firebase, no ad or attribution SDK, no analytics or crash reporting. The dependency graph is checked by `scripts/check_foss.sh` in CI and again against the built APK before upload. Libraries and licences are listed in `THIRD_PARTY_NOTICES.md`.
