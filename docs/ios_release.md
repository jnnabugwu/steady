# Shipping iOS

Builds are made on a Mac with `scripts/build-ios-ipa.sh` and uploaded by hand. Nothing ships
from CI: `test.yml` and `analyze.yml` only check PRs and pushes. fastlane and the Ship iOS
workflow were removed on 2026-12-23.

## Each release

1. Bump the version in `app/pubspec.yaml` in a PR, and merge it.
2. Set the keys the build needs, then build with the build number you want (it has to be
   higher than the last one uploaded for that version):

   ```sh
   export REVENUECAT_API_KEY=appl_...   # without it, the build can't sell the subscription
   export POSTHOG_KEY=phc_...           # without it, no usage events
   scripts/build-ios-ipa.sh --build <N>
   ```

   The script checks the signed app with `scripts/verify-ios-ipa.sh` and stops if anything
   is off. `--help` lists the other options.
3. Upload `app/build/ios/ipa/*.ipa` with Transporter.
4. Test it in TestFlight (`docs/testflight.md`), then submit that build for review in App
   Store Connect.

`REVENUECAT_API_KEY` is RevenueCat's public Apple SDK key, never the Test Store key (`test_`).
`POSTHOG_HOST` is needed only for an EU PostHog project.

## Signing

Day-to-day Xcode builds use automatic signing. The script signs both the archive and the App Store
export with two things that have to be on the Mac, and needs no Apple ID in Xcode:

- **The Apple Distribution certificate and its private key**, for team UXZV3C926U, in the
  login keychain. Keep a backup: Keychain Access → My Certificates → right-click it → Export,
  as a password-protected `.p12`. Never commit it.
- **An App Store provisioning profile named `Steady App Store`.** `app/ios/ExportOptions.plist`
  asks for it by that name.

### Making or renewing the profile

Do this after adding a capability to the App ID (a profile only carries the capabilities the
App ID had when it was made), and when the profile or certificate expires.

1. developer.apple.com → Certificates, Identifiers & Profiles → Identifiers →
   `com.jmagic.steady`. Tick the new capability, if there is one, and save.
2. Profiles. If there's already a `Steady App Store`, delete it, so the name is free.
3. **+** → under **Distribution**, choose **App Store Connect**. Not "iOS App Development":
   that profile only runs on registered devices, and the build script refuses it.
4. App ID `com.jmagic.steady`, then the Apple Distribution certificate that's in your
   keychain, then the name `Steady App Store`.
5. Download it and double-click it. If Xcode doesn't install it, copy it to
   `~/Library/Developer/Xcode/UserData/Provisioning Profiles/`.

For the archive, the script writes `app/ios/Flutter/AppStoreSigning.xcconfig` (never committed), which
`Release.xcconfig` includes, and deletes it when it ends. If a build is killed and the file stays behind,
delete it: with it there, a release build can't run on a phone from Xcode.

Running Steady on a phone from Xcode or `flutter run` still uses Xcode's own development profile. Xcode
needs an Apple ID signed in (Settings → Accounts) when that one has to be renewed: after a new
capability, or once it expires.

## The coach proxy address

Release builds get the coach proxy's address only at build time, as
`--dart-define=COACH_PROXY_URL`; without it every tester's coach says it's off. The build
script reads it from `scripts/coach-proxy-url` (the Production deployment of
`jnnabugwu/steady-backend`), and `scripts/verify-ios-ipa.sh` fails the build if it isn't
compiled in. If the proxy moves, change that one file. A `COACH_PROXY_URL` environment
variable overrides it for a single build.

## Not covered

- **macOS.** The Mac target isn't built or uploaded.
- **The CloudKit production schema deploy** (`docs/cloudkit_schema.md`) is a manual step in
  CloudKit Console.
