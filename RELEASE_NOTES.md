![Freedium banner](https://raw.githubusercontent.com/birmehto/Freedium/main/screenshots/banner.jpg)

## ✨ What's New in v1.4.0

- **🔗 Open Medium links in Freedium** — tap a story in a browser, chat or search result and Freedium can open it directly, with every `medium.com` link recognised.
- **🎨 Reworked Reader Appearance** — a proper sheet with a close control, a live palette preview, theme chips, typefaces that preview themselves and a finer size control.
- **📐 Honest system bars** — transparent, theme-aware status and navigation bars with correct safe areas everywhere, so nothing hides behind them at any Android version or font size.

## 🛠 Under the hood

- Continuous integration: formatting, analysis, the full test suite with coverage and a debug APK build on every change.
- Reader fixes: the WebView is released when the article closes, a missing article no longer retires a working mirror, and the reader chrome survives Android's largest text scale.
- Titles no longer carry the mirror's own `- Freedium` suffix in the library, the share sheet or the remove dialog.
- The reader stylesheet is applied to one `<style>` element updated in place, with a single retry when the document has no root yet.
- `scripts/check_foss.sh` fails CI or a release when a proprietary SDK appears in the dependency graph or the built APK.

## ✨ Included from v1.3.2

- **📦 Reproducible F-Droid builds** — per-ABI `versionCode * 10 + 1/2/3` scheme (`4201`, `4202`, `4203`), deterministic JNI native build (`--build-id=none`), and a canonical release build workspace so F-Droid verifies and ships the upstream-signed APKs.

## 📥 Installation

- **Google Play:** Install and receive automatic updates from [Google Play](https://play.google.com/store/apps/details?id=com.bir.freedium).
- **Direct APK:** Download `Freedium-v1.4.0-universal.apk` (or your device's architecture APK such as `arm64-v8a`) directly from the release assets below.
- **F-Droid:** Freedium is built from source by F-Droid, which signs its own copy — install through F-Droid rather than replacing it with an APK from here.

## 🧩 About these builds

Every APK attached to this release is a FOSS build: no Google Play services, no Firebase, no ad or attribution SDK, no analytics or crash reporting. The dependency graph is checked by `scripts/check_foss.sh` in CI and again against the built APK before upload. Libraries, fonts and licences are listed in `THIRD_PARTY_NOTICES.md`.
