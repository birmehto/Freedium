<div align="center">

<img src="screenshots/banner.jpg" width="660" alt="Freedium"/>

# Freedium

An Android reader for Medium — open any story without the paywall, in typography you chose.

[![CI](https://github.com/birmehto/Freedium/actions/workflows/ci.yml/badge.svg)](https://github.com/birmehto/Freedium/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/birmehto/Freedium?sort=semver&label=release)](https://github.com/birmehto/Freedium/releases/latest)
[![License](https://img.shields.io/github/license/birmehto/Freedium?label=license)](LICENSE)
[![Android](https://img.shields.io/badge/Android-7.0%2B-3DDC84?logo=android&logoColor=white)](#install)

<a href="https://play.google.com/store/apps/details?id=com.bir.freedium"><img src="https://img.shields.io/badge/Google_Play-414141?style=for-the-badge&logo=googleplay&logoColor=white" height="40" alt="Get it on Google Play"/></a>
&nbsp;
<a href="https://github.com/birmehto/Freedium/releases/latest"><img src="https://img.shields.io/badge/Direct_APK-2E8B57?style=for-the-badge&logo=android&logoColor=white" height="40" alt="Download the APK"/></a>

</div>

Freedium is a free, open-source Android client for Medium. It takes a `medium.com` link — pasted, shared from another app, or opened from a browser — and renders the article in a clean reader with the paywall, the pop-ups and the page chrome removed. Libraries and settings stay on the device; there is no account, no advertising, no analytics and no server run by this project.

> **Note**
> Freedium is not affiliated with Medium and hosts no content. It renders pages fetched from public third-party reader mirrors, which are independent of this project and can change or be withdrawn at any time. Articles remain the property of their authors.

## Features

| | |
|---|---|
| **Link intake** | Paste into the home field, share from any app, or open a `medium.com` link and choose Freedium. Tracking parameters are stripped before the request. |
| **Five sources, automatic failover** | Freedium, Freedium Web, Freedium backup, Archive.ph and Archive.is, with per-mirror health tracking so a failing source steps aside. |
| **Library** | Searchable saved stories with per-item delete and confirmation. |
| **Offline copies** | Saving a story keeps its text on the device; removing it frees the space. |
| **Reader controls** | Five palettes including OLED and sepia, four typefaces, and text from 12 to 28 px with a live preview. |
| **Accessibility** | 48 dp touch targets, layouts that hold at 2× system font size, and edge-to-edge system bars. |
| **No telemetry** | No sign-in, no analytics, no crash reporting, no ad SDKs. Two Android permissions: internet and network state. |

## Screenshots

| Home | Library | Reader |
|:---:|:---:|:---:|
| <img src="screenshots/home.jpg" width="210" alt="Home screen"/> | <img src="screenshots/library.jpg" width="210" alt="Library"/> | <img src="screenshots/article_reader.jpg" width="210" alt="Reader"/> |

| Reader appearance | Settings | Share integration |
|:---:|:---:|:---:|
| <img src="screenshots/reader_appearance.jpg" width="210" alt="Reader appearance sheet"/> | <img src="screenshots/settings.jpg" width="210" alt="Settings"/> | <img src="screenshots/share_integration.jpg" width="210" alt="Sharing a link to Freedium"/> |

## Install

| Channel | Distribution |
|---|---|
| **Google Play** | [Store listing](https://play.google.com/store/apps/details?id=com.bir.freedium) with automatic updates. |
| **GitHub releases** | `arm64-v8a`, `armeabi-v7a`, `x86_64` and universal APKs, signed with the project key. |
| **F-Droid** | Built from source by F-Droid using the recipe in [`fdroid/`](fdroid/com.bir.freedium.yml); submission in progress. |

**Requirements** — Android 7.0 (API 24) or newer, about 20–24 MB per split APK and about 62 MB for the universal build. Every build is FOSS: no Play services, no Firebase, no ad or analytics SDK, enforced by [`scripts/check_foss.sh`](scripts/check_foss.sh) in CI and against the published APK.

> **Caution**
> Each channel signs with its own key, so moving between them usually requires uninstalling first. Uninstalling deletes the library, because system backup is disabled by design.

## FAQ

**Does Freedium store my reading history?** No. Favorites, cached text and settings live in a local SQLite database. The only data that leaves the device is the article URL, sent to a mirror when you open a story.

**Which links are accepted?** Article and publication URLs, bare `medium.com/...` addresses, and links found inside shared text or Markdown. Other sites and custom Medium publication domains are rejected rather than half-loaded.

**Why does a story sometimes fail to open?** Mirrors archive on demand and some articles are never captured; others rate-limit by IP. Settings → Preferred Mirror selects a different source, and the Browser action opens the original page.

**Is there an iOS version?** No. Freedium is an Android application.

## Development

```bash
flutter pub get --enforce-lockfile
dart run build_runner build      # Drift codegen, after schema changes
flutter run
```

Flutter is pinned in [`.flutter-version`](.flutter-version). Release builds read `android/key.properties`, which is git-ignored; without it Gradle falls back to the debug key.

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze --fatal-infos
flutter test --coverage
./scripts/check_foss.sh
```

376 tests at 75.1% line coverage. URL normalization, mirror failover, cache eviction, the Drift migration and every screen's widgets are covered. `ArticleWebView` is the exception: its callbacks exist only on a device, so reader changes need a manual check. CI runs all four checks on every push and pull request.

The layers are strict. `lib/core` never imports a screen: it holds the shared models, the reader pipeline (settings, palette, stylesheet, injected scripts), URL rules and mirror resolution, Drift storage behind a `KeyValueStore` seam, and the services for share intents, deep links and clipboard. `lib/features` holds the four screens — home, reader, library, settings — plus the support dialog, each with `controllers/`, `views/` and `widgets/`. Tests mirror `lib` file for file. Every entry point normalises through one URL pipeline and every fetch goes through one resolver, so what one article learns about a mirror helps the next.

## Contributing

Read [CONTRIBUTING.md](CONTRIBUTING.md), keep the four checks green, and open a pull request against `main`. Bug reports are most useful with the failing URL and the mirror involved.

## Support

Bug reports and feature requests belong in the [issue tracker](https://github.com/birmehto/Freedium/issues). If Freedium is useful to you, a star helps other readers find it.

<a href="https://buymeacoffee.com/birmehto"><img src="https://img.shields.io/badge/Buy_me_a_coffee-FFDD00?style=flat-square&logo=buy-me-a-coffee&logoColor=black" alt="Buy me a coffee"/></a>

[![Star History Chart](https://api.star-history.com/svg?repos=birmehto/Freedium&type=Date)](https://star-history.com/#birmehto/Freedium&Date)

---

<div align="center">
<sub>MIT licensed, © 2025–2026 Bir Mehto · <a href="PRIVACY_POLICY.md">Privacy</a> · <a href="CHANGELOG.md">Changelog</a> · <a href="THIRD_PARTY_NOTICES.md">Third-party notices</a></sub>
</div>
