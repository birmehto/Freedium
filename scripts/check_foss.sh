#!/usr/bin/env bash
#
# Fails when a proprietary dependency creeps into the build.
#
# Freedium ships as a FOSS build: no Google Play services, no Firebase, no ad or
# attribution SDK, no analytics. There is no separate "foss flavor" because
# there is nothing to remove — this guard keeps it that way, so a future
# dependency cannot silently turn the release into something F-Droid would
# reject or a privacy claim in the README would no longer cover.
#
# Usage:
#   ./scripts/check_foss.sh          # checks the source tree
#   ./scripts/check_foss.sh app.apk  # also checks a built APK for Google/Firebase classes

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

# Packages whose presence contradicts the FOSS and no-telemetry claims.
DENY_PUB='^(firebase_.*|google_sign_in.*|google_mobile_ads|googleapis.*|in_app_purchase.*|flutter_inappwebview|sentry_flutter|amplitude_.*|posthog_flutter|mixpanel_flutter|appsflyer_sdk|adjust_sdk|facebook_app_events|onesignal_flutter|branch_flutter)$'

# Artifact groups the Android build must not pull in.
DENY_GRADLE='com\.google\.android\.gms|com\.google\.firebase|com\.facebook\.android|com\.appsflyer|com\.adjust\.sdk|io\.branch'

fail=0

if [[ -f pubspec.lock ]]; then
  hits="$(grep -E '^  [a-z0-9_]+:$' pubspec.lock | tr -d ' :' | grep -E "$DENY_PUB" || true)"
  if [[ -n "$hits" ]]; then
    echo "ERROR: proprietary dependency in pubspec.lock:" >&2
    echo "$hits" | sed 's/^/  - /' >&2
    fail=1
  fi
fi

gradle_hits="$(grep -rEn "$DENY_GRADLE" android --include='*.gradle' --include='*.gradle.kts' 2>/dev/null || true)"
if [[ -n "$gradle_hits" ]]; then
  echo "ERROR: proprietary Android dependency declared in Gradle:" >&2
  echo "$gradle_hits" | sed 's/^/  - /' >&2
  fail=1
fi

# Optional: the built artifact is the real proof, since a transitive dependency
# can arrive without a matching line in either manifest.
if [[ $# -ge 1 ]]; then
  apk="$1"
  if [[ ! -f "$apk" ]]; then
    echo "ERROR: APK not found: $apk" >&2
    exit 1
  fi
  if unzip -l "$apk" | grep -qE 'com/google/(android/gms|firebase)/'; then
    echo "ERROR: $apk contains Google Play services or Firebase classes" >&2
    fail=1
  fi
fi

if [[ $fail -ne 0 ]]; then
  echo >&2
  echo "The FOSS build must stay free of proprietary SDKs. Remove the dependency," >&2
  echo "or stop advertising a FOSS build and a no-telemetry privacy policy." >&2
  exit 1
fi

echo "FOSS check passed: no proprietary SDKs in the dependency graph."
