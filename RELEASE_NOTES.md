![Freedium banner](https://raw.githubusercontent.com/birmehto/Freedium/main/screenshots/banner.jpg)

## ✨ What's New in v1.3.2

- **📦 Reproducible F-Droid builds** — per-ABI `versionCode * 10 + 1/2/3` scheme (`4101`, `4102`, `4103`), deterministic JNI native build (`--build-id=none`), and canonical release build workspace so F-Droid verifies and ships the upstream-signed APKs.

## ✨ Included from v1.3.1

- **📦 F-Droid compliance** — pinned Flutter SDK version (`.flutter-version`), per-ABI F-Droid build recipe, and strictly monotonic version code (`8`, split `1008`/`2008`/`4008`).

## ✨ Included from v1.3.0

- **🖌️ Redesigned UI** — a fresh editorial masthead, Lucide icons, calmer spacing and one shared motion system across Home, Library, Settings and the reader.
- **📖 Better reader** — the theme is applied before the first paint, pop-ups are blocked at their source, and links shared into the app work every time.
- **⚡ Smaller and faster** — tightened R8 rules cut DEX classes by 41% and raise obfuscation to 85%; the universal APK is about 58 MB.
- **📦 F-Droid ready** — bundled fonts, reproducible build settings, fastlane metadata and a step-by-step [submission guide](FDROID.md).
- **✍️ Clearer URL errors** — validation messages sit below the field, update as you type and clear the moment the link is fixed.
- **⚖️ Honest credits** — a short, friendly Licenses & Credits dialog and a full third-party notices file.

## 📥 Installation

- **Google Play:** Install and receive automatic updates from [Google Play](https://play.google.com/store/apps/details?id=com.bir.freedium).
- **Direct APK:** Download `Freedium-v1.3.2-universal.apk` (or your device's architecture APK such as `arm64-v8a`) directly from the release assets below.
