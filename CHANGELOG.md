# Changelog

All notable changes to Freedium are documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.5.0] - 2026-12-19

### Added
- **In-app browser** for links inside articles, with redirect unwrapping (`medium.com/r/`, Google, Facebook), back/forward/refresh controls, copy link, and open-in-browser actions.
- **Article thumbnails in Library**: extracts `og:image` / `twitter:image` (with lazy-image fallback from cached offline HTML for older saved stories) while skipping tiny images and avatars.
- **Editorial loading shimmer** (`ArticleLoadingShimmer`) shown during the initial article load, matching light and dark themes and respecting reduced-motion settings.
- **Subtle offline-ready indicator** beside saved stories in Library backed by `ArticleCacheStore.cachedUrls()`.
- **Reading progress bar** at the top of the article (`#freedium-read-progress`, GPU-composited, excluded from saved offline HTML).
- **Dedicated `Licenses & Credits` page** replacing the popup dialog, with Flutter's package license browser.
- **Shared `AppSpacing` scale** (`lib/core/theme/app_spacing.dart`) for consistent spacing across Home, Library, Settings, Reader Appearance, and Licenses.
- **Scribe mirror** (`scribe.rawbit.ninja`) replacing the retired legacy backup mirror.

### Changed
- **Reader Appearance sheet redesigned** around a single grouped card with pure circular Theme swatches (diagonal split for System, distinct Dark vs OLED rims), circular `Aa` Typeface badges, a dual-anchor hairline slider with halo thumb, and a live-scaling preview in Settings (hidden inside the reader so the real article updates live behind the sheet).
- **Streamlined article saving**: removed the redundant saved/removed snackbar — the pulsing filled heart in the app bar provides immediate feedback.
- **Reader polish & performance**: parallelized startup init, non-blocking cache total refresh, one-shot lazy image promotion, cached contrast luminance lookups, `pre:has(button)` spacing so copy buttons never overlap code line 1, `70ch` max line width, table/kbd/mark/hr styling, and duplicate `onPageFinished` deduplication.
- **Cleaner architecture**: split `app_controllers.dart` into `theme_controller.dart`, `reader_settings_controller.dart`, and `library_controller.dart` (keeping barrel re-exports); added shared `ExternalLauncher`, `configureSafeWebView`, `_watchCacheStore`, and memoized `filteredFavoritesProvider`.
- **Cache store optimization**: SQL byte-length checks (`LENGTH(CAST(html AS BLOB))`) avoid loading multi-MB HTML bodies into RAM on overwrite/remove; eviction now loops across multiple batches; `LibraryStore` caches metadata in memory.
- **Release & repo polish**: pinned `.flutter-version` to `3.50.3` with a release-script guard for reproducible F-Droid builds, streamlined SEO README, updated issue/PR templates, and added `.github/FUNDING.yml`.
- **Licenses page**: removed the font licenses section from the in-app page (repo-level `THIRD_PARTY_NOTICES.md` remains intact).

### Fixed
- `ShareIntentService` now rejects non-Medium URLs and bare `medium.com/` homepages, matching `DeepLinkService`.
- Guarded `ArticleController._extractMetadata()` against stale `originalUrl` writes after async navigation.
- Fixed `SettingsController` re-reading `PackageInfo` on rebuilds, cached `_cachedAppVersion`, added `ref.mounted` guards, and removed redundant `themeMode` state writes.
- Fixed `HomeController` and `FavoritesController` text-controller lifecycles inside `build()` and added `ref.mounted` guards after async awaits.
- Fixed popup/new-window handling for text-node click targets and `target="_blank"` links so they route to the in-app browser.
- Removed unused `showThemeDialog`, `showCreditsDialog`, and `clearPublishedAt` code.

## [1.4.0] - 2026-12-13

### Added
- **Open Medium links in Freedium.** `medium.com` links now register as a `VIEW` target, so a story tapped in a browser, chat or search result can open straight in the reader instead of the paywall.
- **Reader Appearance sheet rebuilt**: drag handle and close control, a live palette preview, theme chips with swatches, typeface rows whose `Aa` sample is painted on the reader's own paper and ink, and a −/slider/+ size control.
- **Continuous integration** (`.github/workflows/ci.yml`): format check, analyzer, the full test suite with coverage, and a debug APK build, using the Flutter version pinned in `.flutter-version`.
- Clear control in the library search, URL keyboard and go action on Home, and `Aa` samples in the typeface list.

### Changed
- **Edge-to-edge system bars**: transparent status and navigation bars with theme-aware icon brightness, and the three-button navigation scrim disabled, so no grey band sits under the tab bar on Android 15+.
- Every screen and sheet now applies its safe-area insets; the appearance sheet no longer lets its last control sit under the navigation bar.
- Touch targets: 56 dp settings rows, 48 dp dialog options, chevrons on every tappable row.
- Snackbars are floating, rounded and inset from the system bars.
- Reader chrome and the tab bar use minimum heights instead of fixed ones, so they grow with the system font size.
- **Readable style application**: the reader stylesheet now lives in one `<style>` element that is updated in place, so an unchanged sheet is never re-parsed on page load or settings change; the injector reports whether it applied, so a document without a root is retried once instead of failing silently.
- **Project structure**: the shared models and the whole reader pipeline moved to `lib/core/models/` and `lib/core/reader/`, so `lib/core` no longer imports a screen; tests now mirror `lib/` file for file.

### Fixed
- The reader released its WebView when the page closed; before, a later theme or font change ran JavaScript against a disposed view.
- A 4xx from a mirror (a story it never archived, or a bot check) no longer counts against that mirror's health; only transport errors and 5xx do.
- The action strip no longer overflows at Android's largest text scale, and the reading estimate steps aside instead of colliding with the title.
- **Titles no longer carry the mirror suffix.** Mirrors return "Story - Freedium" as the page title, so a saved story showed that suffix in the share sheet and in the library's remove dialog. The extractor strips it, and stored favorites are cleaned when read.
- **The text-size slider no longer resized the app.** The appearance sheet's preview was drawn at the chosen size and multiplied by the OS font scale, so dragging the slider grew the sheet's own text while the article — a WebView that ignores that scale — was the only thing it was meant to change. The preview is now a fixed 16 px miniature and only the value label moves.
- `.gitignore` lost a rule that matched nothing (gitignore has no trailing comments), gained Play service-account and fastlane key patterns, and duplicates were removed.

## [1.3.2] - 2026-12-02

### Changed
- Added per-ABI `versionCode * 10 + abiCode` scheme in `android/app/build.gradle.kts` (`1` = `armeabi-v7a`, `2` = `arm64-v8a`, `3` = `x86_64`) via `androidComponents.onVariants`.
- Disabled the ELF GNU build-id in `:jni` (`-Wl,--build-id=none`) and standardized release builds in `/var/tmp/com.bir.freedium` for bit-for-bit reproducible F-Droid builds.
- Updated F-Droid recipe to follow `templates/build-flutter.yml` with `binary:` release APK URLs and `AllowedAPKSigningKeys`.

## [1.3.1] - 2026-12-02

### Changed
- Pinned the Flutter SDK version in `.flutter-version` (`3.50.1`) for deterministic F-Droid builds.
- Updated F-Droid packaging metadata to use per-ABI APK splits, `AutoUpdateMode` / `UpdateCheckMode`, and explicit `AntiFeatures` descriptions.
- Bumped Android `versionCode` to `8` (`1008` / `2008` / `4008` for split APKs) so it is strictly newer than `v1.2.0` (`7`).

## [1.3.0] - 2026-11-27

### Added
- **F-Droid readiness**: bundled fonts, reproducible build settings, fastlane metadata and a copy-ready `fdroiddata` recipe in `fdroid/` (see the F-Droid section of `CONTRIBUTING.md`).
- **One shared motion system** (`AppAnimator`) for page routes, state swaps, entrances and toggle pulses, used across Home, Library, Settings and the reader.
- **Lucide icons** (`lucide_icons_flutter`) across the UI, with the filled Material heart reserved for the saved state so "already in the library" is unmistakable.
- **Five reading sources** in the fallback chain: Freedium Mirror, Freedium Web, Freedium backup, Archive.ph and Archive.is, with redirect-host aliases so archive hops stay inside the reader.
- **Full-bleed launcher icon** for every density and a proper white monochrome layer for themed Android icons.
- **Startup failure screen** and lifecycle write flushing so a corrupt database explains itself and pending preference writes reach SQLite before the app is killed.
- Tests for the animator, mirror catalogue, URL edge cases, Home, ArticlePage, FavoriteTile, settings dialogs, AppShell and utilities.

### Changed
- Migrated the app to a Riverpod-based architecture with scoped controllers and app-wide service providers.
- Hardened `ArticleUrl`: rejects invalid ports, control characters and oversized input; normalizes scheme, host, trailing root dots and default ports; canonicalization is exception-safe.
- Introduced a raw `{url}` mirror template alongside the encoded `{original}` one, so prefix-style archive mirrors build correct URLs.
- Performance: cached `ThemeData`, decoded reader settings and `DateFormat`, and hoisted the markdown-link regex out of the hot path.
- UI consistency pass: aligned top spacing, uppercase tracking, icon sizes, Settings subtitles (readable names instead of stored ids) and accent-colored switches.
- The reader keeps a single save control — the heart in the app bar.
- Fonts are bundled and runtime fetching is disabled; the app no longer contacts Google Fonts.
- The Android build no longer writes developer dependency metadata or the local VCS revision into the APK.

### Fixed
- The reader now applies its palette before the first paint and blocks pop-ups at document start; both helpers existed but were never wired up.
- The same article can be shared into the app again; a restored launch intent still lands on Home instead of reopening the last story.
- The preferred mirror stays first without shuffling the rest of the catalog.
- Sentence punctuation after a shared link no longer becomes part of the URL.
- The Home URL field no longer leaves a stale validation message after the link is corrected or cleared.
- Freedium Web mirror used a path suffix that answered every article with a 404; it now uses its `/read?url=` route.
- Favorited articles show a filled heart; the duplicate Save action in the reader strip is gone.
- Malformed palette values no longer fall back to a transparent white WebView background.
- Default ports, trailing root dots and out-of-range ports no longer produce duplicate or unopenable canonical URLs.

## [1.2.0] - 2026-11-24

### Added
- **Redesigned UI screenshots** for Home, Library, Settings, Reader Appearance, Article Reader and Share Integration, plus a new Play banner.
- `THIRD_PARTY_NOTICES.md` with library, font, icon and content attributions.
- Refreshed the README around the redesigned UI and the new screenshots.

### Changed
- **R8 rules tightened**: removed the blanket Flutter keeps and rely on the embedding's `@Keep` annotations and generated plugin rules. DEX classes down 41%, obfuscation rate up to 85%, universal APK about 58 MB.
- **Licenses & Credits** is now a short, friendly dialog that covers the legal bit without the wall of text.
- Updated the MIT copyright range, tidied the README legal section, and set the version to 1.2.0 (build 7).


## [1.1.5] - 2026-10-26

### Added
- Direct APK download links in README alongside Google Play Store.
- Clean release script supporting keystore-free APK generation.

### Changed
- Standardized transient messages on Flutter's official `SnackBar` and `ScaffoldMessenger`.
- Upgraded package dependencies: `drift`, `material_3_expressive`, `material_ui`.
- Moved `fake_async` to `dev_dependencies`.

### Removed
- Removed Google Mobile Ads integration and deprecated `.env` configurations.

## [1.1.2] - 2026-10-13

### Added
- **Support the project (opt-in rewarded ads)**
  - A floating action button on Home opens a "Support Freedium" dialog offering two ways to help: a short rewarded video, or a one-off "buy me a coffee" donation.
  - Ads go through an `AdService` seam (`lib/core/services/ad_service.dart`): the Google Mobile Ads implementation is warmed up at startup so a video is ready before the support flow opens, and platforms without the SDK (Linux desktop) degrade to "no ad available" instead of failing.
  - Ad ids are never committed: `envied` reads them from a git-ignored `.env` into an obfuscated `env.g.dart`, and `android/app/build.gradle.kts` injects the application id into the manifest from the same file. Without a `.env` the build falls back to Google's public test ids, so a fresh clone still builds and serves test ads.
- **Offline reading**
  - Favoriting an article also keeps it on the device, so it opens again with no connection and falls back to the stored copy when every mirror fails. Removing the favorite removes the copy, so there is nothing left behind to clean up.
  - Nothing is stored just because an article was read.
  - An "Offline copy" banner marks a story being read from the device, with a retry action to go back online.
  - `ArticleCacheStore` keeps bodies in their own Drift table, capped at 24 MB in total and 2 MB per article, evicting the oldest first and never evicting favorites.
- **Reading progress**
  - Scroll position is stored per article and restored on the next open, with the reader's place also shown in the article bar.
  - "Continue reading" in the library offers the articles that were started and not finished, most recent first.
  - `ReadingProgressStore` keeps one small row per article so the list is a query rather than a scan of stored JSON.
- **Mirror / source system**
  - Dedicated `ArticleResolver` with per-source health tracking and automatic fallback to the next healthy mirror.
  - Preferred-source and auto-fallback controls in Settings.
- **Reader improvements**
  - Article metadata extraction (title, author, publication, word count, reading time, published date).
  - Reader theme selection (System / Light / Dark / Sepia / OLED), font family, and font size.
  - Reader actions: favorite, share, copy link, open in browser, find.
- **Theme modes** — System / Light / Dark full-app theme selection.
- **Tests** for the URL source of truth, mirror resolver, library store, article cache and reading progress stores, the offline reader flow, the continue-reading section, reader settings/models, article models, support/ad flow, and widget flows (311 tests total).
- **CI workflow** (`.github/workflows/ci.yml`) — code generation (`dart run build_runner build`), format check, `flutter analyze`, `flutter test`, and an Android debug build on every pull request.

### Changed
- **Privacy promises now match the app.** The README and privacy policy no longer claim there are no ads or no advertising identifiers. No ad is ever shown unless the user chooses to watch one, though the SDK is warmed up at startup: the app initializes Google Mobile Ads and requests a single rewarded ad so the video is ready without a wait. That startup request — which is what lets Google Mobile Ads use the device advertising identifier — is the only ad traffic a user who never watches anything generates.
- **Ad configuration moved out of the source.** The rewarded unit is obfuscated into a git-ignored `env.g.dart` by `envied`, and the Android build passes `ADMOB_APP_ID` from the same git-ignored `.env` into the manifest as the `admobAppId` placeholder, so no real AdMob id is ever committed. The manifest still declares `com.google.android.gms.permission.AD_ID`.
- **iOS support removed.** The `ios/` project and its metadata references are gone; the supported targets are Android and Linux. Android share intents, the WebView reader, and Drift storage are unaffected.
- **Storage** is split into `PreferencesStore` (settings) and `LibraryStore` (favorites + article metadata) behind a `KeyValueStore` interface, backed by Drift/SQLite in production and `MemoryKeyValueStore` in tests. Writes are serialized so concurrent updates cannot interleave. Article bodies and reading positions sit in their own Drift tables rather than in the key-value store, which would load every row on startup.
- **Reader** renders with the official `webview_flutter` plugin, migrated from `flutter_inappwebview`; the saved copy is served with `loadHtmlString` so it and the fetched page go through the same path.
- **URL handling** has a single source of truth in `ArticleUrl`: it normalizes markdown links, bare hosts, and shared text, strips tracking parameters, and is the only validator used by the home form, share intents, favorites, and the resolver.
- **Share intents** are Android-only and reactive, so a link shared while the app is open is picked up without a restart.
- **Android manifest** no longer claims `http`/`https` `VIEW` filters it never handled, and backups are disabled with explicit data-extraction rules.
- **Release signing** is now conditional on `android/key.properties`; a fresh clone can still produce a debug-signed release build instead of failing.
- **A loaded article no longer sits behind a spinner.** The loading indicators are now dismissed as soon as the WebView reports the document on screen (`onPageCommitVisible`), not only once `onLoadStop` arrives — a backend that paints the article and never reports the load finishing otherwise left the reader with a progress bar and a blocking spinner on top of an article that had already rendered.
- **WebView plugin** — the reader moved from `flutter_inappwebview` to the official `webview_flutter`, and `android/app/proguard-rules.pro` no longer keeps the old plugin's classes. The document-start scripts (early styles, popup-window guard) are now injected when the page starts rather than as native document-start user scripts; the ES-compat polyfills were dropped (any WebView new enough to run the reader already ships them) and the popup script was trimmed to just its `window.open`/`target="_blank"` guards, since dialog suppression now belongs to the platform handlers and overlay hiding to the stylesheet. The reader's scroll-diagnostics logging and its `window.scrollTo(0, 0)` reset injection are gone. `webview_flutter` has no Linux implementation, so the article reader no longer renders on Linux desktop; it remains unaffected on Android.

### Removed
- **Find-in-article** — the find bar, its WebView `findInteractionController` wiring, and the associated controller state were removed. Android's native find-in-page remains available in the WebView.
- **Settings → Storage** — the section that reported how much was stored and cleared every saved article in one action. Favorites now own the stored copies: adding one keeps the article, removing one drops it, and there is no cache screen left to keep in step.
- Dead offline/save-article scaffolding (`SavedArticle`, `LibraryStore.saveArticle`) that no code path could reach.
- Unused URL-validator wrapper, logging helpers, dead routes, and duplicate reactive state.
- All `// ignore:` lint suppressions from `lib/`.

## [1.1.1] - 2026-09-?? (Unreleased portion below)

### Changed
- See `RELEASE_NOTES.md` for the v1.1.1 release summary (architecture cleanup, share-intent integration, M3 Expressive UI, automated release script, scroll memory, engine auto-failover).

## [1.1.0] - 2026-??-?? (Previous release — historical)

- Share-to-read intent, reading progress, favorites, adjustable font size, settings.