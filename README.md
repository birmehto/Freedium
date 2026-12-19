<div align="center">

<img src="screenshots/banner.jpg" width="100%" alt="Freedium — Free Open-Source Medium Article Reader App for Android" />

# Freedium

**Free, open-source (FOSS) Medium reader for Android — read without paywalls or distractions.**

Built with Flutter. No ads. No accounts. Save stories offline.

[![CI](https://github.com/birmehto/Freedium/actions/workflows/ci.yml/badge.svg)](https://github.com/birmehto/Freedium/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/birmehto/Freedium?sort=semver&color=198A19)](https://github.com/birmehto/Freedium/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/birmehto/Freedium/total?label=downloads&color=198A19)](https://github.com/birmehto/Freedium/releases)
[![License](https://img.shields.io/github/license/birmehto/Freedium)](LICENSE)
![Android](https://img.shields.io/badge/Android-7.0%2B-3DDC84?logo=android&logoColor=white)

<a href="https://play.google.com/store/apps/details?id=com.bir.freedium"><img src="https://img.shields.io/badge/Google_Play-151515?style=for-the-badge&logo=googleplay&logoColor=white" height="38" alt="Get Freedium on Google Play" /></a>
&nbsp;
<a href="https://github.com/birmehto/Freedium/releases/latest"><img src="https://img.shields.io/badge/Download_APK-198A19?style=for-the-badge&logo=android&logoColor=white" height="38" alt="Download Freedium APK for Android" /></a>

</div>

## Open-source Medium reader for Android

The **Freedium Android app** turns supported Medium links into a clean, customizable reading experience without paywalls, pop-ups, or clutter. Paste a link, share from your browser, or tap `medium.com` URLs directly to read Medium articles offline — free and open-source with Flutter.

## Screenshots

<div align="center">
<table>
  <tr>
    <td align="center"><img src="screenshots/article_reader.jpg" width="200" alt="Freedium distraction-free Medium article reader for Android" /><br /><sub><b>Read</b></sub></td>
    <td align="center"><img src="screenshots/library.jpg" width="200" alt="Freedium offline Medium article library with cover thumbnails" /><br /><sub><b>Save</b></sub></td>
    <td align="center"><img src="screenshots/reader_appearance.jpg" width="200" alt="Freedium reader dark, sepia, and OLED themes, fonts, and text size" /><br /><sub><b>Personalize</b></sub></td>
    <td align="center"><img src="screenshots/home.jpg" width="200" alt="Freedium Android home screen — paste any Medium URL" /><br /><sub><b>Open a link</b></sub></td>
  </tr>
</table>
</div>

## Features

| Feature | Experience |
| :--- | :--- |
| Clean reader | Enjoy long-form articles in a distraction-free layout. |
| Share & read | Open supported Medium links directly from other Android apps. |
| Offline library | Save articles locally, browse cover thumbnails and search saved stories. |
| Personalization | Choose from five themes, four typefaces and adjustable text size with live preview. |
| Reading progress | Track your position with a subtle scroll-progress indicator. |
| In-app browser | Follow article links without leaving Freedium, with navigation and link controls. |
| Automatic fallback | Cycles across Freedium, Freedium Web, Scribe, Archive.ph, and Archive.is when a source is unavailable. |
| Privacy-focused | No ads, accounts or integrated analytics. |

## Getting started

1. Install from [Google Play](https://play.google.com/store/apps/details?id=com.bir.freedium) or download the latest **Freedium APK** from [GitHub Releases](https://github.com/birmehto/Freedium/releases/latest).
2. Copy a supported Medium article link, or share it to Freedium using the Android share menu.
3. Open the article and start reading. Favorite it to save a local copy for offline access.

**Requirements:** Android 7.0 or later. An internet connection is required to fetch articles that are not already saved.

## Privacy & transparency

- No accounts, no ads, and no integrated analytics.
- Saved articles are stored locally using SQLite.
- Common tracking parameters are removed from supported article URLs.
- Fonts are bundled for offline use.
- Network requests are made to third-party sources, which may receive your IP address, requested URLs and other connection metadata.

Read the [Privacy Policy](PRIVACY_POLICY.md) and [Third-Party Notices](THIRD_PARTY_NOTICES.md) for more information.

## Frequently asked questions

<details>
<summary><b>How do I read Medium articles for free on Android?</b></summary>

Install Freedium from Google Play or download the latest **Freedium APK** from GitHub Releases, then paste or share any supported `medium.com` link to open the full article in a clean reader.

</details>

<details>
<summary><b>Which links are supported?</b></summary>

Freedium supports `medium.com` and `*.medium.com` article URLs, including links embedded in shared text or Markdown. Custom publication domains are not currently supported.

</details>

<details>
<summary><b>Can I read articles offline?</b></summary>

Yes. Favorite a successfully loaded story to save it locally. The offline article cache supports up to 2 MB per article and 24 MB in total.

</details>

<details>
<summary><b>Why isn't an article loading?</b></summary>

Article availability depends on the selected third-party mirror. Some articles may not be accessible, and mirrors may experience outages or rate limits. Change your preferred source in Settings or open the original article in your browser.

</details>

<details>
<summary><b>Is Freedium available for iOS?</b></summary>

Freedium currently supports Android only.

</details>

<details>
<summary><b>Which themes and fonts are available?</b></summary>

Themes: System, Light, Dark, Sepia and OLED. Fonts: System, Georgia, Inter and Merriweather. Reader text size is adjustable from 12 to 28 px.

</details>

## Development

Built with **Flutter**, **Riverpod** and **Drift**.

<details>
<summary><b>Build from source</b></summary>

Use the Flutter SDK version specified in [`.flutter-version`](.flutter-version).

```bash
git clone https://github.com/birmehto/Freedium.git
cd Freedium
flutter pub get --enforce-lockfile
flutter run
```

Run the project checks before submitting changes:

```bash
./scripts/check_foss.sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
```

The project keeps shared infrastructure in `lib/core/` and feature-specific code in `lib/features/`. Core code must not depend on features.

</details>

## Contributing

Contributions, feedback and bug reports are welcome.

- [Report a bug or request a feature](https://github.com/birmehto/Freedium/issues)
- [Contribution guidelines](CONTRIBUTING.md)
- [Changelog](CHANGELOG.md)

## Support the project

Freedium is an independent, open-source project. If you find it useful, consider [starring the repository](https://github.com/birmehto/Freedium) or supporting its development.

<a href="https://buymeacoffee.com/birmehto"><img src="https://img.shields.io/badge/Buy_me_a_coffee-FFDD00?style=flat-square&logo=buy-me-a-coffee&logoColor=black" alt="Buy me a coffee" /></a>

<details>
<summary><b>Star history</b></summary>

[![Star History Chart](https://api.star-history.com/svg?repos=birmehto/Freedium&type=Date)](https://star-history.com/#birmehto/Freedium&Date)

</details>

## Disclaimer

Freedium is an independent project and is not affiliated with Medium. It does not host articles; content is retrieved from third-party sources whose availability may change. Please respect authors' rights and the applicable terms of the original publications.

## License

Released under the [MIT License](LICENSE).

---

<div align="center">
  <sub>Made for readers. Open to everyone.</sub><br />
  <sub>© 2025–2026 Bir Mehto · <a href="PRIVACY_POLICY.md">Privacy</a> · <a href="THIRD_PARTY_NOTICES.md">Third-Party Notices</a></sub>
</div>
