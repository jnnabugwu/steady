#!/usr/bin/env bash
# Build a signed, App Store Connect-ready Steady .ipa for TestFlight.
#
# Usage:
#   scripts/build-ios-ipa.sh                  # version + build from app/pubspec.yaml
#   scripts/build-ios-ipa.sh --bump           # build number + 1 (pubspec edited, NOT committed)
#   scripts/build-ios-ipa.sh --build 7        # set the build number explicitly (NOT committed)
#   scripts/build-ios-ipa.sh --check --open   # gates first, open the archive when done
#
# Options:
#   --pull        git pull --ff-only before building
#   --clean       flutter clean first (slower, safest)
#   --bump        increment the +N build number in app/pubspec.yaml (not committed)
#   --build N     set the build number to N (not committed)
#   --check       run scripts/analyze.sh and scripts/test.sh --all first
#   --open        open the archive in Xcode's Organizer when done
#   -h, --help    show this help
#
# Signing: the archive and the App Store export are both signed with the
# "Steady App Store" profile, by name, so neither needs an Apple ID in Xcode
# (automatic signing failed with "No Accounts" after a new capability). For the
# archive the script writes app/ios/Flutter/AppStoreSigning.xcconfig, which
# Release.xcconfig includes, and removes it when it ends; the export's is
# app/ios/ExportOptions.plist. The script checks the profile
# is installed first; docs/ios_release.md says how to make it. TestFlight
# rejects a build number that isn't higher than the last one uploaded for the
# same version: use --bump or --build.
#
# Output: app/build/ios/ipa/*.ipa and app/build/ios/archive/Runner.xcarchive.
# The script then checks the signed app with scripts/verify-ios-ipa.sh:
# team, HealthKit, the iCloud container, production push, production App
# Attest, the encryption flag, and iPhone-only.
#
# Usage sharing: set POSTHOG_KEY (the phc_ project key) and, for an EU
# project, POSTHOG_HOST=https://eu.i.posthog.com in the environment, and
# they're passed in with --dart-define. Without POSTHOG_KEY the build sends
# nothing anywhere. With it, App Store and TestFlight installs send anonymous
# usage events, on by default with a switch in Settings (checked at runtime:
# app/lib/usage_sharing.dart). Either way the PostHog SDK is linked, and its
# privacy manifest declares usage data, so the App Privacy label has to say so
# (docs/technical_decisions.md, "Usage events from App Store builds too").
#
# Purchases (the coach's subscription, #181): set REVENUECAT_API_KEY to
# RevenueCat's public Apple SDK key (appl_...) and it's passed in with
# --dart-define. Without it the build can't sell or read the subscription.
# Never a Test Store key (test_...): RevenueCat's SDK crashes a release build
# with one on purpose, so the app ignores it outside debug builds.
#
# Two weeks free for 1.0's coach users (#188): set EARLY_COACH_OFFER_CODE to
# the custom offer code from App Store Connect and the paywall shows it to
# phones where the coach was used on 1.0. Never in the repo.
#
# No flavors, env files or CocoaPods: plugins are integrated with Swift
# Package Manager. The one build-time setting is the coach proxy's address
# (steady-backend, Production), passed as --dart-define=COACH_PROXY_URL from
# scripts/coach-proxy-url; set COACH_PROXY_URL in the environment to override.
#
# Written against bash 3.2 (macOS's default /bin/bash).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_DIR="$ROOT/app"
TEAM_ID="UXZV3C926U"
# Without it the app has no proxy address and the coach reports itself off.
COACH_PROXY_URL="${COACH_PROXY_URL:-$(tr -d '[:space:]' < "$ROOT/scripts/coach-proxy-url")}"

PULL=0; CLEAN=0; BUMP=0; CHECK=0; OPEN=0; SET_BUILD=""
while [ $# -gt 0 ]; do
  case "$1" in
    --pull)  PULL=1 ;;
    --clean) CLEAN=1 ;;
    --bump)  BUMP=1 ;;
    --build)
      shift; SET_BUILD="${1:?--build needs a number}"
      case "$SET_BUILD" in
        ''|*[!0-9]*) echo "--build needs a whole number, got: $SET_BUILD" >&2; exit 2 ;;
      esac
      ;;
    --check) CHECK=1 ;;
    --open)  OPEN=1 ;;
    -h|--help) awk 'NR > 1 && /^#/ { sub(/^# ?/, ""); print; next } NR > 1 { exit }' "$0"; exit 0 ;;
    *) echo "unknown option: $1 (see --help)" >&2; exit 2 ;;
  esac
  shift
done

step() { printf '\n\033[1;36m==> %s\033[0m\n' "$1"; }
warn() { printf '\033[1;33mWARNING: %s\033[0m\n' "$1" >&2; }
die()  { printf '\033[1;31mERROR: %s\033[0m\n' "$1" >&2; exit 1; }

command -v flutter    >/dev/null || die "flutter is not on PATH"
command -v xcodebuild >/dev/null || die "Xcode command line tools not found (xcode-select --install)"

cd "$ROOT"
if [ "$PULL" = 1 ]; then
  step "git pull --ff-only"
  git pull --ff-only
fi
step "Repo state"
git log --oneline -1 || true
[ -z "$(git status --porcelain)" ] || \
  warn "uncommitted changes in the working tree WILL be included in this build"

# --- version / build number (app/pubspec.yaml) ---
cd "$APP_DIR"
VLINE=$(grep -E '^version:[[:space:]]' pubspec.yaml | head -1 | awk '{print $2}')
case "$VLINE" in
  *+*) ;;
  *) die "app/pubspec.yaml version '$VLINE' has no +build number; use the form 1.0.0+1" ;;
esac
VNAME="${VLINE%%+*}"; VNUM="${VLINE##*+}"
case "$VNUM" in
  ''|*[!0-9]*) die "build number '$VNUM' in app/pubspec.yaml isn't a whole number" ;;
esac
if   [ -n "$SET_BUILD" ]; then VNUM="$SET_BUILD"
elif [ "$BUMP" = 1 ];     then VNUM=$((VNUM + 1))
fi
if [ "$VLINE" != "$VNAME+$VNUM" ]; then
  step "app/pubspec.yaml version -> $VNAME+$VNUM (not committed)"
  # The new version goes in through the environment, never into the Perl
  # source, so nothing passed on the command line can run as code.
  STEADY_VERSION="$VNAME+$VNUM" perl -0pi -e 's/^version:.*/version: $ENV{STEADY_VERSION}/m' pubspec.yaml
fi
echo "Building Steady $VNAME ($VNUM), team $TEAM_ID"

if [ "$CHECK" = 1 ]; then
  step "Gates: analyze + tests"
  "$ROOT/scripts/analyze.sh" --all
  "$ROOT/scripts/test.sh" --all
fi

if [ "$CLEAN" = 1 ]; then
  step "flutter clean"
  flutter clean
fi

step "flutter pub get"
flutter pub get

# Remove the last run's output first. `flutter build ipa` exits 0 when the
# archive builds but the export fails, so a stale .ipa left here would be
# verified (and reported) as if it were this build.
rm -rf build/ios/ipa build/ios/archive

DEFINES=()
if [ -n "${POSTHOG_KEY:-}" ]; then
  DEFINES+=("--dart-define=POSTHOG_KEY=$POSTHOG_KEY")
  [ -n "${POSTHOG_HOST:-}" ] && DEFINES+=("--dart-define=POSTHOG_HOST=$POSTHOG_HOST")
  echo "Usage sharing: on for App Store and TestFlight installs (${POSTHOG_HOST:-https://us.i.posthog.com})"
else
  echo "Usage sharing: off (no POSTHOG_KEY in the environment)"
fi

case "${REVENUECAT_API_KEY:-}" in
  "") echo "Purchases: off (no REVENUECAT_API_KEY in the environment)" ;;
  appl_*)
    DEFINES+=("--dart-define=REVENUECAT_API_KEY=$REVENUECAT_API_KEY")
    echo "Purchases: on (RevenueCat)"
    ;;
  test_*) die "REVENUECAT_API_KEY is a Test Store key; a release build needs the appl_ key" ;;
  *) die "REVENUECAT_API_KEY must be RevenueCat's public Apple SDK key (appl_...)" ;;
esac

if [ -n "${EARLY_COACH_OFFER_CODE:-}" ]; then
  DEFINES+=("--dart-define=EARLY_COACH_OFFER_CODE=$EARLY_COACH_OFFER_CODE")
  echo "Early coach offer: on"
else
  echo "Early coach offer: off (no EARLY_COACH_OFFER_CODE in the environment)"
fi

# The export signs with this profile (ExportOptions.plist). Fail now, not
# after a 2-minute archive, if it isn't installed, isn't an App Store one (a
# development profile lists devices) or lacks App Attest.
PROFILE_NAME="Steady App Store"
profile_problem() { # prints nothing when a usable profile is installed
  local f p problem="isn't installed on this Mac"
  for f in "$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"/*.mobileprovision \
           "$HOME/Library/MobileDevice/Provisioning Profiles"/*.mobileprovision; do
    [ -f "$f" ] || continue
    p=$(security cms -D -i "$f" 2>/dev/null) || continue
    [ "$(printf '%s' "$p" | plutil -extract Name raw - 2>/dev/null)" = "$PROFILE_NAME" ] || continue
    case "$p" in
      *ProvisionedDevices*) problem="is a development or ad hoc profile, not an App Store one"; continue ;;
    esac
    case "$p" in
      *appattest*associated-domains*|*associated-domains*appattest*) return 0 ;;
      *) problem="was made without App Attest or Associated Domains" ;;
    esac
  done
  printf '%s' "$problem"
}
PROBLEM=$(profile_problem)
[ -z "$PROBLEM" ] || die "the \"$PROFILE_NAME\" profile $PROBLEM. Make it at developer.apple.com and double-click it: docs/ios_release.md, \"Making or renewing the profile\"."

# Only while this runs, so Xcode and `flutter run` keep signing automatically.
SIGNING="$APP_DIR/ios/Flutter/AppStoreSigning.xcconfig"
trap 'rm -f "$SIGNING"' EXIT
cat > "$SIGNING" <<EOF
CODE_SIGN_STYLE = Manual
CODE_SIGN_IDENTITY[sdk=iphoneos*] = Apple Distribution
PROVISIONING_PROFILE_SPECIFIER[sdk=iphoneos*] = $PROFILE_NAME
EOF

step "flutter build ipa (release, App Store Connect)"
flutter build ipa --release \
  --build-name="$VNAME" \
  --build-number="$VNUM" \
  --export-options-plist=ios/ExportOptions.plist \
  --dart-define=COACH_PROXY_URL="$COACH_PROXY_URL" \
  ${DEFINES[@]+"${DEFINES[@]}"} \
  || die "build failed. If it's signing: the \"$PROFILE_NAME\" profile is missing something the app now has, or its certificate isn't in the keychain. Make it again: docs/ios_release.md, \"Making or renewing the profile\""

IPA=$(ls -t build/ios/ipa/*.ipa 2>/dev/null | head -1 || true)
if [ -z "$IPA" ]; then
  if [ -d build/ios/archive/Runner.xcarchive ]; then
    # The archive is this build; only the export failed. With the profile
    # installed that's almost always the Apple Distribution certificate's
    # private key missing from the keychain, or the
    # profile made without a capability the app now has.
    [ "$OPEN" = 1 ] && open build/ios/archive/Runner.xcarchive
    die "the archive built ($VNAME ($VNUM)) but no .ipa was exported (see the export error above). Check: security find-identity -v -p codesigning lists \"Apple Distribution: Jordan Nnabugwu (UXZV3C926U)\"; and that the profile was made with that certificate, after the last capability was added (docs/ios_release.md)"
  fi
  die "no .ipa was exported; check signing in Xcode (see above)"
fi

# --- verify what App Review will see ---
"$ROOT/scripts/verify-ios-ipa.sh" "$IPA" "$VNAME" "$VNUM"

SIZE=$(du -h "$IPA" | awk '{print $1}')
printf '\n\033[1;32mDONE\033[0m  app/%s  (%s)  version %s (%s)\n' "$IPA" "$SIZE" "$VNAME" "$VNUM"
cat <<EOF

Upload to App Store Connect / TestFlight, either:
  - Xcode: open app/build/ios/archive/Runner.xcarchive > Distribute App >
    App Store Connect > Upload
  - Transporter.app: drag in  $APP_DIR/$IPA
Then in App Store Connect > TestFlight, add the build to the external group
and submit it for Beta App Review (docs/testflight.md).
EOF

if [ "$OPEN" = 1 ]; then
  open build/ios/archive/Runner.xcarchive
fi
