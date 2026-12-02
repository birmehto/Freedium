<!--TEMPLATE FOR NEW APP INCLUSION! For updates or other types of MRs replace the text below-->



## Abstract for new app inclusion

### Please introduce the functions and usage of your app in summary, and also attach some screenshots.

**Freedium** (`com.bir.freedium`) is a free, open-source Android reader for Medium articles, built with Flutter.

- Paste any Medium or custom-domain article URL on the Home tab (or share a link directly from any browser/app via Android's **Share to Freedium** `ACTION_SEND` intent) and tap **Unlock**.
- Read the story in a distraction-free WebView reader with customizable appearance (System, Light, Dark, Sepia, and OLED themes, font family, and text size) applied before first paint and pop-ups blocked at document start.
- Save stories to your on-device library (backed by Drift/SQLite) for offline reading, scroll-position restoration, and library search.
- Configure a preferred mirror or let Freedium fall back automatically across five public mirrors (`freedium-mirror.cfd`, `freedium-mirror-web.vercel.app`, `freedium.cfd`, `archive.ph`, `archive.is`).
- All fonts are bundled (`GoogleFonts.config.allowRuntimeFetching = false`), and there are no accounts, ads, analytics, or telemetry.

![Home](https://raw.githubusercontent.com/birmehto/Freedium/main/fastlane/metadata/android/en-US/images/phoneScreenshots/home.png){width="220"}
![Article Reader](https://raw.githubusercontent.com/birmehto/Freedium/main/fastlane/metadata/android/en-US/images/phoneScreenshots/article_reader.png){width="220"}
![Reader Appearance](https://raw.githubusercontent.com/birmehto/Freedium/main/fastlane/metadata/android/en-US/images/phoneScreenshots/reader_appearance.png){width="220"}
![Library](https://raw.githubusercontent.com/birmehto/Freedium/main/fastlane/metadata/android/en-US/images/phoneScreenshots/library.png){width="220"}
![Settings](https://raw.githubusercontent.com/birmehto/Freedium/main/fastlane/metadata/android/en-US/images/phoneScreenshots/settings.png){width="220"}
![Share Integration](https://raw.githubusercontent.com/birmehto/Freedium/main/fastlane/metadata/android/en-US/images/phoneScreenshots/share_integration.png){width="220"}

### Please elaborate why you wrote this app. Please highlight the unique functions it provides over other similar apps in F-Droid.

I built Freedium because reading Medium links shared across Android browsers and messaging apps was tedious without a dedicated reader that handles mirror outages, formatting, and offline reading cleanly.

Compared to similar apps already on F-Droid (such as FreeView):

1. **Full offline article storage & library search**: Favoriting a story saves the rendered HTML locally in Drift/SQLite (`ArticleCacheStore`), so saved articles remain readable completely offline even when all mirrors are down, alongside "Continue reading" scroll-position tracking and instant library search.
2. **Pre-paint reader theming & popup blocking**: Reader theme, font family (using bundled offline fonts), and font size are injected before first paint to prevent light/dark flicker, and pop-ups/redirects are blocked at document start.
3. **Automatic mirror health tracking & failover**: Tracks consecutive mirror failures per session and automatically falls back across 5 mirrors (including archive redirect-host handling for `archive.ph`/`is`/`today`/`md`/`li`/`vn`/`fo`).
4. **Robust URL normalization & live share handling**: Strips tracking parameters, Markdown link wrappers, and trailing punctuation from shared text, and handles live re-shares without restarting the app.

## Checklist

### Policy

* [x] The app complies with the [inclusion policy](https://f-droid.org/docs/Inclusion_Policy). _Pay special attention to Quality point 6._ (Actively developed since December 2025.)
* [x] The original app author has been notified (and does not oppose the inclusion). If you are not the author, please paste the link of the reply from the author. (I am the author, `@birmehto`.)
* [x] The upstream app source code repo contains the app metadata in a [Fastlane](https://gitlab.com/snippets/1895688) or [Triple-T](https://gitlab.com/snippets/1901490) folder structure. The summary and description must be included and images, icon, and changelog should also be provided for better user experience. The `en-US` locale must be included.

### Docs

* [x] Please read [the guide](https://gitlab.com/fdroid/fdroiddata/-/blob/master/CONTRIBUTING.md) first if this is your first contribution.
* [x] Please make sure your metadata follows the best practice in [our templates](https://gitlab.com/fdroid/fdroiddata/tree/master/templates).
* [x] Please read the [Build Metadata Reference](https://f-droid.org/docs/Build_Metadata_Reference/) and make sure your metadata is valid.
* [x] Please read the [Quick Start Guide](https://f-droid.org/en/docs/Submitting_to_F-Droid_Quick_Start_Guide/).

### Merge Request Setup

* [x] The title of this merge request should follow "New app: app name" format.
* [x] Please make sure your fdroiddata fork is public and your branch is not protected. See <https://docs.gitlab.com/user/project/repository/branches/protected/>.
* [x] Please read [our Git guide](https://gitlab.com/fdroid/wiki/-/wikis/Tips-for-fdroiddata-contributors/Git-Usage) if you don't know how to rebase your branch. Don't rebase your branch if there is no conflict.
* [x] All related [fdroiddata](https://gitlab.com/fdroid/fdroiddata/issues) and [RFP issues](https://gitlab.com/fdroid/rfp/issues) have been referenced in this merge request (No RFP issue; supersedes closed `!59424` which did not use the MR template.)
* [x] Please only submit one app in one MR.

### Metadata

* [x] Metadata must be put in `metadata/<applicationId>.yml`.
* [x] Metadata must be a valid YAML file.
* [x] Metadata must use LF as line ending.
* [x] Don't add summary/description/changelog/images or anything that should be provided in upstream repo. Please check the Changes tab to make sure there is no other unrelated files added in the MR.
* [x] Releases are tagged and auto update is enabled unless there is a special reason.
* [x] There is an issue tracker and contact info of the author so that we can report bugs and contact the author.
* [x] An AuthorName must be added. It doesn't need to be the real name.
* [x] External repos are added as git submodules instead of srclibs. You can update git submodules without opening an MR in this repo and the submodule is covered by our scanner. (Uses `flutter@stable` srclib pinned to upstream `.flutter-version`, per `templates/build-flutter.yml`.)
* [ ] Enable [Reproducible Builds](https://f-droid.org/docs/Reproducible_Builds). We'll use your signature for improved security/reliability, also allowing users to switch between different channels. Do note that if you don't enable reproducible build then the apk will be signed with our key so you can't enable it later. If you can't enable this, please add the reasons here. (Reason: Flutter embeds the local build directory path into `libapp.so` via `dart_plugin_registrant.dart`, and upstream releases are currently built locally rather than inside the F-Droid `buildserver` container, so F-Droid should sign the APKs.)
* [x] Setup abi split if the APK is large and the splitted ones can be much smaller. (Split per ABI into `armeabi-v7a`, `arm64-v8a`, and `x86_64`, ~11–12 MB each vs ~59 MB universal.)
* [x] Only the latest versions should be kept in the metadata before it's merged. If you update the metadata, please replace the old versions with the new ones.
* [x] Don't add any disabled versions in the metadata.
* [x] The `commit` field should be the full hash. Please don't use tag or branch in commit.

### Pipeline

* [x] All pipelines should pass.
* [x] All warnings and errors in the Reports tab should be fixed or explained.
* [x] F-Droid CI runners are under GitLab's FOSS program, so there's no need for you to pay for any CI time. If Gitlab starts asking for phone numbers or credit cards don't submit anything, just leave a note in the MR so we know we need to trigger the CI.

---------------------

/label ~"New App"
