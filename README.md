<div align="center">

<img src="screenshots/banner.jpg" width="680" alt="Freedium — read Medium stories without the paywall"/>

# Freedium

**Read Medium stories without the paywall — a free, open-source Android reader.**

[![CI](https://github.com/birmehto/Freedium/actions/workflows/ci.yml/badge.svg)](https://github.com/birmehto/Freedium/actions/workflows/ci.yml)
[![Latest release](https://img.shields.io/github/v/release/birmehto/Freedium?label=release&sort=semver)](https://github.com/birmehto/Freedium/releases/latest)
[![License](https://img.shields.io/github/license/birmehto/Freedium?label=license)](LICENSE)
[![Platform](https://img.shields.io/badge/platform-Android%207.0%2B-3DDC84?logo=android&logoColor=white)](#install)
[![Stars](https://img.shields.io/github/stars/birmehto/Freedium?style=flat&label=stars)](https://github.com/birmehto/Freedium/stargazers)

<a href="https://play.google.com/store/apps/details?id=com.bir.freedium"><img src="https://img.shields.io/badge/Google_Play-Get_it-414141?style=for-the-badge&logo=googleplay&logoColor=white" alt="Get it on Google Play"/></a>
&nbsp;
<a href="https://github.com/birmehto/Freedium/releases/latest"><img src="https://img.shields.io/badge/%E2%AC%87%EF%B8%8F_Download_APK-2E8B57?style=for-the-badge&logo=android&logoColor=white" alt="Download APK"/></a>

</div>

---

Hit a **Medium paywall** and want to read the rest of the article? Freedium opens any `medium.com` story in a clean, distraction-free reader — no account, no subscription, no ads, no tracking, and nothing sent to a server of ours.

It is a **Flutter app for Android** (7.0 and newer) that you can install from Google Play or as a signed APK, and it does four things well: it gets the story, it strips the clutter, it remembers what you saved, and it stays out of your way.

## Why people keep it installed

- **It just opens the article.** Paste a link, share it from any app, or tap a `medium.com` link and pick Freedium. No copying URLs into a browser tab full of pop-ups.
- **It survives dead mirrors.** Five sources — Freedium mirrors plus archive.today — with automatic failover and per-mirror health tracking, so one failing service doesn't cost you the article.
- **It makes reading pleasant.** Five palettes (including OLED black and sepia), four typefaces, 12–28 px text, and a library that keeps the stories you actually want — offline.

## Screenshots

| Home | Library | Reader |
|:---:|:---:|:---:|
| <img src="screenshots/home.jpg" width="210" alt="Home screen with URL field"/> | <img src="screenshots/library.jpg" width="210" alt="Saved stories library"/> | <img src="screenshots/article_reader.jpg" width="210" alt="Distraction-free article reader"/> |

| Reader appearance | Settings | Share to Freedium |
|:---:|:---:|:---:|
| <img src="screenshots/reader_appearance.jpg" width="210" alt="Reader appearance options"/> | <img src="screenshots/settings.jpg" width="210" alt="Settings screen"/> | <img src="screenshots/share_integration.jpg" width="210" alt="Android share sheet sending a link to Freedium"/> |

## Features

| | |
|---|---|
| **Unlock a story** | Works with `medium.com` articles and publication subdomains such as `towardsdatascience.medium.com`. |
| **Share to read** | Freedium registers as an Android share target, and as a handler for `medium.com` links. |
| **Library** | Search saved stories, swipe to remove, confirmation before anything is lost. |
| **Offline copies** | Favoriting keeps the article text on the device; unfavoriting frees it. |
| **Reader controls** | Palette, typeface and text size, with a live preview inside the appearance sheet. |
| **Five sources** | Freedium, Freedium Web, Freedium backup, Archive.ph and Archive.is. |
| **No accounts, no telemetry** | No sign-in, no analytics, no crash reporting, no ad SDKs. Two Android permissions: internet and network state. |
| **Accessible by default** | 48 dp touch targets and layouts that survive the 2× system font size and edge-to-edge system bars. |

## Getting a story in

1. **Paste a link** on the home screen — `https://medium.com/@author/story-abc123` becomes the article.
2. **Or share it**: from Chrome, Twitter/X, a chat app, anywhere. Freedium appears in the share sheet.
3. **Or tap a Medium link** and choose Freedium when Android asks what to open it with.

Tracking parameters (`?utm_source=…`, `&ref=…`) are stripped before the request, and links that aren't Medium are rejected instead of half-loading.

## Install

| Channel | Notes |
|---|---|
| [**Google Play**](https://play.google.com/store/apps/details?id=com.bir.freedium) | Automatic updates. Recommended for most people. |
| [**GitHub releases**](https://github.com/birmehto/Freedium/releases/latest) | `arm64-v8a`, `armeabi-v7a`, `x86_64` and universal APKs, signed with the project key. |
| **F-Droid** | Builds from source with the bundled recipe in [`fdroid/`](fdroid/com.bir.freedium.yml); submission in progress. |

Requires **Android 7.0 (API 24)** or newer. Split APKs are about 20–24 MB; the universal APK is about 62 MB.

> 🔐 **Each channel signs with its own key**, so switching between them usually means uninstalling first — and uninstalling deletes your library, because system backup is disabled by design.

> ⚠️ **Freedium isn't affiliated with Medium and hosts no stories.** It renders pages fetched from public third-party reader mirrors, which are independent of this project and can change or disappear without notice. Stories belong to their authors — if a piece is worth your time, consider the writer's membership.

## FAQ

**Is Freedium free?** Yes, and it has no paid tier, no ads and no account. It is MIT-licensed open source.

**Does it store my reading history?** No. Favorites, cached article text and settings stay in a local SQLite database on your phone. The only thing that leaves the device is the article URL, sent to a mirror when you open a story. Details in [PRIVACY_POLICY.md](PRIVACY_POLICY.md).

**Which Medium links work?** Article and publication URLs, bare `medium.com/...` addresses, links inside shared text or Markdown, and `medium.com` links opened from a browser. Custom Medium publication domains and other sites are rejected.

**A story won't load — why?** Usually the mirrors don't have it (they archive on demand and some articles are never captured) or they're temporarily unreachable. Settings → Preferred Mirror lets you pick a different source; the in-app Browser button opens the original page.

**Is there an iOS or web version?** No. Freedium is Android only.

**Can I build it myself?** Yes — see [Development](#development). Flutter 3.50.1, about two minutes to a debug build.

## Development

```bash
flutter pub get --enforce-lockfile
dart run build_runner build          # Drift codegen; re-run after schema changes
flutter run
```

Flutter is pinned in [`.flutter-version`](.flutter-version). Release builds read `android/key.properties`, which is git-ignored; without it Gradle falls back to the debug key.

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze --fatal-infos
flutter test --coverage
```

376 tests at 75.1% line coverage. URL normalization, mirror failover, cache eviction, the Drift migration and every screen's widgets are covered; the one gap is `ArticleWebView`, whose callbacks only exist on a device, so verify reader changes by hand. CI runs all three commands on every push and pull request.

**Layout.** `lib/core` is the bottom layer and never imports a screen: `models/` for the shared types, `reader/` for settings, palette, stylesheet and the injected scripts, `network/` for URL rules and mirror resolution, `storage/` behind a `KeyValueStore` seam, `services/` for share intents, deep links and clipboard. `lib/features` holds the five screens, each cut the same way (`controllers/`, `views/`, `widgets/`). Tests mirror `lib/` file for file. Every entry point normalizes through one URL pipeline and every fetch goes through one resolver, so what one article learns about a mirror helps the next.

## Contributing

Read [CONTRIBUTING.md](CONTRIBUTING.md), keep the three checks green, then open a pull request against `main`. Bug reports that name the failing URL and mirror are the fastest to fix. Everything else — issues, feature ideas, translations, doc fixes — is welcome in the [issue tracker](https://github.com/birmehto/Freedium/issues).

## Support

If Freedium saves you a subscription or two, a star helps the next reader find it — and coffee keeps the mirrors running.

<a href="https://buymeacoffee.com/birmehto"><img src="https://img.shields.io/badge/Buy_me_a_coffee-FFDD00?style=for-the-badge&logo=buy-me-a-coffee&logoColor=black" alt="Buy me a coffee"/></a>

[![Star History Chart](https://api.star-history.com/svg?repos=birmehto/Freedium&type=Date)](https://star-history.com/#birmehto/Freedium&Date)

---

<div align="center">
<sub>MIT licensed, © 2025–2026 Bir Mehto · <a href="PRIVACY_POLICY.md">Privacy</a> · <a href="CHANGELOG.md">Changelog</a> · <a href="THIRD_PARTY_NOTICES.md">Third-party notices</a></sub>
</div>
