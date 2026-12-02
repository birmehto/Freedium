# Publishing Freedium on F-Droid

F-Droid has no upload console. Apps are added by opening a merge request against
the [`fdroiddata`](https://gitlab.com/fdroid/fdroiddata) repository on GitLab,
where a maintainer reviews the recipe and the build server rebuilds the app from
source. This guide covers everything on our side of that process.

The app repository contains:

- `fastlane/metadata/android/en-US/` — title, descriptions, changelogs (`<versionCode>.txt`), icon, and screenshots. F-Droid reads these directly from the source repository.
- `.flutter-version` — pinned Flutter SDK tag (`3.50.1`) checked out during F-Droid `prebuild`.
- `fdroid/com.bir.freedium.yml` — a copy-ready recipe template for `fdroiddata` (replace `commit:` with the full 40-character commit hash of the release tag before committing to `fdroiddata`).
- `fdroid/MR_DESCRIPTION.md` — a pre-filled copy of `fdroiddata`'s `.gitlab/merge_request_templates/Default.md`.

## 1. Publish a tagged release

F-Droid builds a specific commit, not a branch head, and `fdroiddata` requires
the **full 40-character commit hash** in `commit:`.

```bash
git checkout main
git pull
git tag -a v1.3.2 -m "Freedium 1.3.2"
git push origin main v1.3.2
git rev-parse v1.3.2^{commit}
```

Make sure `pubspec.yaml` says `version: 1.3.2+410` and that the tag points at that
commit. Before tagging, verify the build locally:

```bash
flutter pub get --enforce-lockfile
dart run build_runner build
flutter analyze
flutter test
flutter build apk --release --split-per-abi --target-platform=android-arm
flutter build apk --release --split-per-abi --target-platform=android-arm64
flutter build apk --release --split-per-abi --target-platform=android-x64
```

The release build works without `android/key.properties`: Gradle falls back to
the debug key and F-Droid replaces the signature with its own.

## 2. Fork `fdroiddata`

On GitLab, open <https://gitlab.com/fdroid/fdroiddata> and click **Fork**, or use
the CLI:

```bash
glab repo fork fdroid/fdroiddata --clone
cd fdroiddata
git fetch upstream
git checkout -b com.bir.freedium upstream/master
```

Make sure your `fdroiddata` fork is public and the `com.bir.freedium` branch is
**not protected** in GitLab repository settings.

## 3. Add the recipe

Copy only `metadata/com.bir.freedium.yml` into `fdroiddata` (do **not** add
`summary.txt`, descriptions, or images inside `fdroiddata` — F-Droid reads
those from upstream `fastlane/`), and replace `commit: v1.3.2` with the full
40-character hash from `git rev-parse v1.3.2^{commit}`:

```bash
cp /path/to/Freedium/fdroid/com.bir.freedium.yml metadata/com.bir.freedium.yml
git add metadata/com.bir.freedium.yml
git commit -m "New app: Freedium"
```

If you have `fdroidserver` installed, validate the metadata before pushing:

```bash
fdroid lint com.bir.freedium
```

At minimum, confirm the YAML parses:

```bash
python3 -c "import yaml; yaml.safe_load(open('metadata/com.bir.freedium.yml'))"
```

## 4. Open the merge request

- **Title** must follow `"New app: app name"` format: `New app: Freedium`
- **Description** must follow `fdroiddata`'s `.gitlab/merge_request_templates/Default.md`
  (use `fdroid/MR_DESCRIPTION.md` verbatim).

```bash
git push -u origin com.bir.freedium
glab mr create \
  --repo fdroid/fdroiddata \
  --source-branch com.bir.freedium \
  --target-branch master \
  --title "New app: Freedium" \
  --description "$(cat /path/to/Freedium/fdroid/MR_DESCRIPTION.md)"
```

## 5. What to expect

- All GitLab CI jobs (`fdroid lint`, `check source code`, `checkupdates`, `fdroid build`, `check apk`, etc.) must pass with zero unexplained warnings.
- A maintainer reviews the metadata, template checklist, license, anti-features, and screenshots. Questions are posted on the MR — reply there.
- Reviews can take weeks; F-Droid is volunteer-run. Do not open multiple open MRs for the same app.
- Once merged, `AutoUpdateMode: Version` and `UpdateCheckMode: Tags` automatically pick up future `vX.Y.Z` tags using `pubspec.yaml` and `.flutter-version`.
