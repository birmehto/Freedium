<div align="center">

<img src="screenshots/banner.jpg" width="680" alt="Freedium — Free Open-Source Medium Reader App for Android"/>

# Freedium

<h3>Open-Source Medium Reader for Android — Read Articles Free, Without Paywalls</h3>

[![CI](https://github.com/birmehto/Freedium/actions/workflows/ci.yml/badge.svg)](https://github.com/birmehto/Freedium/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/birmehto/Freedium?sort=semver&label=release)](https://github.com/birmehto/Freedium/releases/latest)
[![License](https://img.shields.io/github/license/birmehto/Freedium?label=license)](LICENSE)
![Android](https://img.shields.io/badge/Android-7.0%2B-3DDC84?logo=android&logoColor=white)

<br/>

<a href="https://play.google.com/store/apps/details?id=com.bir.freedium"><img src="https://img.shields.io/badge/Google_Play-414141?style=for-the-badge&logo=googleplay&logoColor=white" height="40" alt="Get Freedium on Google Play"/></a>
&nbsp;
<a href="https://github.com/birmehto/Freedium/releases/latest"><img src="https://img.shields.io/badge/Download_APK-2E8B57?style=for-the-badge&logo=android&logoColor=white" height="40" alt="Download Freedium APK for Android"/></a>

</div>

<br/>

The **Freedium Android app** is a free, open-source (FOSS) reader built with Flutter that lets you read Medium articles without a paywall, pop-ups, or clutter. Paste a link, share from any app, or tap `medium.com` URLs directly to read distraction-free and save stories offline — with no account, ads, or tracking.

## Features

- **Open Medium links anywhere** — paste, use Android Share, or open `medium.com` links directly; strips tracking parameters (`utm_*`, `fbclid`, etc.) automatically.
- **5-mirror automatic failover** — cycles across Freedium, Freedium Web, Freedium (backup), Archive.ph, and Archive.is (`archive.today`) with health tracking so down mirrors step aside.
- **Save Medium articles offline** — favorite any story to store its text locally in SQLite for offline reading, with instant search and clean titles.
- **Customizable typography** — 5 themes (System, Light, Dark, Sepia, OLED), 4 fonts (System, Georgia, Inter, Merriweather), and 12–28 px sizing with live preview.
- **Private & verified FOSS** — only `INTERNET` and `ACCESS_NETWORK_STATE` permissions, bundled offline fonts, no analytics or Play services (enforced by [`scripts/check_foss.sh`](scripts/check_foss.sh)).

## Screenshots

<div align="center">

| Home | Library | Reader |
| :---: | :---: | :---: |
| <img src="screenshots/home.jpg" width="210" alt="Freedium Android home screen"/> | <img src="screenshots/library.jpg" width="210" alt="Save Medium articles offline library"/> | <img src="screenshots/article_reader.jpg" width="210" alt="Distraction-free Medium article reader"/> |

| Appearance | Settings | Share Integration |
| :---: | :---: | :---: |
| <img src="screenshots/reader_appearance.jpg" width="210" alt="Reader dark, sepia, and OLED themes and font settings"/> | <img src="screenshots/settings.jpg" width="210" alt="Freedium Android app settings"/> | <img src="screenshots/share_integration.jpg" width="210" alt="Share a Medium link directly to Freedium"/> |

</div>

## FAQ

- **How do I read Medium articles for free on Android?** Install Freedium from Google Play or download the latest **Freedium APK**, then paste or share any `medium.com` link to open the full article in a clean reader.
- **Can I save Medium articles to read offline?** Yes. Favorite any story to keep a local copy on your device (up to 2 MB per article, 24 MB total).
- **Is Freedium safe, ad-free, and private?** Yes. It is open-source (MIT), requires no login, contains no ads or trackers, and disables Android backup. Only the article URL you open is sent to the selected mirror. See [PRIVACY_POLICY.md](PRIVACY_POLICY.md).
- **Why did a Medium story fail to load?** Some stories are not archived yet or a mirror may rate-limit. Switch sources in **Settings → Preferred Mirror** or tap **Browser** to open the original link.
- **Which Medium links are supported?** `medium.com` and `*.medium.com` URLs (including bare links and links inside shared text or Markdown). Custom publication domains are not supported.
- **Is there a Freedium app for iOS?** No. Freedium is currently built for Android only.

> **Disclaimer:** Freedium is not affiliated with Medium and hosts no content. Articles are fetched from independent third-party mirrors that may change or go offline at any time.

## Development

Built with **Flutter** (`3.50.3` in [`.flutter-version`](.flutter-version)), **Riverpod**, and **Drift** (`lib/core/` never imports `lib/features/`).

```bash
flutter pub get --enforce-lockfile
flutter run

# Checks run in CI
./scripts/check_foss.sh && dart format --output=none --set-exit-if-changed lib test && flutter analyze && flutter test
```

Contributions are welcome — see [CONTRIBUTING.md](CONTRIBUTING.md). Bug reports and feature requests go in [Issues](https://github.com/birmehto/Freedium/issues).

## Support

If Freedium is useful to you, consider starring the repo or buying a coffee.

<a href="https://buymeacoffee.com/birmehto"><img src="https://img.shields.io/badge/Buy_me_a_coffee-FFDD00?style=flat-square&logo=buy-me-a-coffee&logoColor=black" alt="Buy me a coffee"/></a>

[![Star History Chart](https://api.star-history.com/svg?repos=birmehto/Freedium&type=Date)](https://star-history.com/#birmehto/Freedium&Date)

---

<div align="center">
<sub>MIT License · © 2025–2026 Bir Mehto · <a href="PRIVACY_POLICY.md">Privacy</a> · <a href="CHANGELOG.md">Changelog</a> · <a href="THIRD_PARTY_NOTICES.md">Third-Party Notices</a></sub>
</div>
