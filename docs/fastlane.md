# Shipping iOS with fastlane + GitHub Actions

Nothing ships on its own. `test.yml` and `analyze.yml` run on every PR and push. The
**Ship iOS** workflow (`.github/workflows/ship-ios.yml`) runs only when you start it:
Actions → Ship iOS → Run workflow. Pick a lane:

| Lane | What it does | What it doesn't do |
| --- | --- | --- |
| `beta` | Builds a signed `.ipa`, checks it with `scripts/verify-ios-ipa.sh`, uploads it to TestFlight | Add it to a tester group, or submit it for Beta App Review (App Store Connect, `docs/testflight.md`) |
| `release` | Submits a build that's already in TestFlight for App Store review | Rebuild anything, edit metadata or screenshots, or publish once approved |

So there are three points where you decide: running `beta`, running `release`, and pressing
**Release this version** in App Store Connect after Apple approves (the lane sets
`automatic_release: false`). `release` ships the exact binary testers had. It never makes a new
build.

The lanes live in `app/ios/fastlane/Fastfile`. The fastlane version is pinned by
`app/ios/Gemfile.lock`.

## Version and build numbers

- **Version** (`1.0.0`): the part before `+` in `app/pubspec.yaml`. To ship a new version,
  bump it in a PR as usual.
- **Build number**: `beta` uses one more than the larger of TestFlight's latest build and the
  pubspec's `+N`. Nothing is committed back, so you never have to bump it by hand.
- `release` submits the latest TestFlight build for the pubspec version, or the build
  number you type into the workflow's `build_number` box.

## The coach proxy address

Release builds get the coach proxy's address only at build time, as
`--dart-define=COACH_PROXY_URL`; without it every tester's coach says it's off. `beta` and
`scripts/build-ios-ipa.sh` both read it from `scripts/coach-proxy-url` (the Production
deployment of `jnnabugwu/steady-backend`), and `scripts/verify-ios-ipa.sh` fails the build if
it isn't compiled in. If the proxy moves (a custom domain, say), change that one file. A
`COACH_PROXY_URL` environment variable overrides it for a single build.

## One-time setup

### 1. App Store Connect API key (CI's login)

App Store Connect → Users and Access → Integrations → App Store Connect API → Team Keys →
**+**. Name it `GitHub Actions`, role **App Manager**. Download the `.p8` file (you only get
one download) and note the **Key ID** and the **Issuer ID** shown above the table.

With this key, CI never uses your Apple ID, password or a 2FA code.

### 2. A private repo for signing assets (match)

fastlane `match` keeps one Apple Distribution certificate and one App Store provisioning
profile, encrypted, in a git repo. CI pulls them read-only. Create an **empty, private** repo,
e.g. `jnnabugwu/steady-certificates`. It has to be private: this repo is public, and the
encryption passphrase is the only thing protecting a public copy.

### 3. Create the certificate and profile (on your Mac, once)

```sh
cd app/ios
bundle install
export MATCH_GIT_URL=https://github.com/jnnabugwu/steady-certificates.git
bundle exec fastlane match appstore
```

It asks for your Apple ID (this run only) and a **passphrase**. Keep the passphrase in your
password manager: it's `MATCH_PASSWORD`. match creates an Apple Distribution certificate and
a profile named `match AppStore com.jmagic.steady`. The profile gets its capabilities
(HealthKit, iCloud/CloudKit, push) from the App ID, which Xcode's automatic signing has
already set up. App Attest isn't one of them yet: enable it and regenerate the profile with
the steps below.

**After a capability is added to the App ID, regenerate the profile.** A profile only carries
the capabilities the App ID had when it was made, and the `beta` lane fails to sign an
entitlement its profile doesn't have. App Attest (#150) is the case so far:

1. developer.apple.com → Certificates, Identifiers & Profiles → Identifiers →
   `com.jmagic.steady` → tick **App Attest** → Save.
2. On your Mac, with the same variables as above:
   `cd app/ios && bundle exec fastlane match appstore --force`. `--force` renews the
   profile (with the new capability) and pushes it to the match repo; the certificate is
   kept.
3. For Debug builds on a device, Xcode's automatic signing refreshes its development
   profile on the next build (Signing & Capabilities shows it).

`scripts/verify-ios-ipa.sh` then checks the IPA's App Attest environment is `production`.

If Apple says you've reached the limit on distribution certificates, revoke one you no longer
use (Certificates, Identifiers & Profiles), then run it again.

Day-to-day Xcode work keeps automatic signing. Only the `beta` lane switches Runner to
match's profile, for that one build, and it restores `project.pbxproj` afterwards.

### 4. A read-only token for CI to clone that repo

GitHub → Settings → Developer settings → Fine-grained tokens → Generate. Give it access to
`steady-certificates` only, with **Contents: Read-only**. Then:

```sh
printf '%s' 'jnnabugwu:<the token>' | base64
```

The output is `MATCH_GIT_BASIC_AUTHORIZATION`.

### 5. Repository secrets

In `jnnabugwu/steady` → Settings → Secrets and variables → Actions → New repository secret:

| Secret | Value |
| --- | --- |
| `ASC_KEY_ID` | Key ID from step 1 |
| `ASC_ISSUER_ID` | Issuer ID from step 1 |
| `ASC_KEY_P8` | Full contents of the `.p8` file, including the `BEGIN`/`END` lines |
| `MATCH_GIT_URL` | `https://github.com/jnnabugwu/steady-certificates.git` |
| `MATCH_PASSWORD` | The passphrase from step 3 |
| `MATCH_GIT_BASIC_AUTHORIZATION` | The base64 string from step 4 |
| `POSTHOG_KEY` | The PostHog project key (`phc_…`): App Store and TestFlight installs send anonymous usage events, on by default (`docs/technical_decisions.md`, "Usage events from App Store builds too"). Unset, the build sends nothing. |
| `POSTHOG_HOST` | Optional. `https://eu.i.posthog.com` for an EU PostHog project; the default is the US host. |
| `EARLY_COACH_OFFER_CODE` | The custom offer code (two weeks free, both plans) for people who used the coach on 1.0 (#188). The paywall shows it only on phones where the coach was used before 1.1.0. Unset, no offer is shown. |
| `REVENUECAT_API_KEY` | RevenueCat's public Apple SDK key (`appl_…`), for the coach's subscription (#181, `docs/technical_decisions.md`, "The coach is paid"). Never the Test Store key (`test_…`): RevenueCat's SDK crashes a release build with one on purpose, so the lane refuses it. Unset, the build can't sell or read the subscription. |

Secrets aren't passed to workflows triggered from forks, and only people with write access to
the repo can start a `workflow_dispatch` run.

### 6. Before the first `release`

The `release` lane skips metadata and screenshots, so the App Store listing (description,
screenshots, privacy details, App Review contact info) has to be filled in once in App Store
Connect. After that, a release is one workflow run.

## Running it

**Not yet on GitHub's runners:** the coach needs Xcode 27 (the iOS 27 SDK), and GitHub's macOS
images stop at Xcode 26.6 for now. Until they add it, a `beta` run stops at its "Xcode 27"
step with an error saying so; upload from your Mac instead (below). The run picks Xcode 27 up
by itself once the image has it. `release` builds nothing, so it works either way.

1. Merge to `main`, and let `test.yml` go green.
2. Actions → Ship iOS → Run workflow → branch `main` → lane `beta`. This takes about 15–25
   minutes. The build then processes in App Store Connect for another 5–30.
3. Test it in TestFlight.
4. When you're happy: Run workflow → lane `release` (leave `build_number` blank for the
   latest build, or type one in).
5. After Apple approves, press **Release this version** in App Store Connect.

Standard GitHub-hosted runners, macOS included, are free for public repos, so runs don't cost
anything while this repo is public.

### Running a lane on your Mac

Export the same variables (`ASC_*`, `MATCH_GIT_URL`, `MATCH_PASSWORD`). You don't need
`MATCH_GIT_BASIC_AUTHORIZATION` locally, since your own git credentials work. Then
`cd app/ios && bundle exec fastlane ios beta`.

**`scripts/build-ios-ipa.sh`** builds the same signed `.ipa` without the lane, for uploading
through Transporter. It archives with Xcode's automatic (development) signing and exports
with match's profile by name (`app/ios/ExportOptions.plist`), so **the export needs no Apple
ID in Xcode**. Before this (builds 9 to 11), the export used automatic signing too, and failed
with "No Accounts" and a cached store profile without App Attest whenever Xcode wasn't signed
in. The script checks for the profile first.

The archive step still uses Xcode's cached development profile (`iOS Team Provisioning
Profile: com.jmagic.steady`, valid until 2027-11-04). It needs an Apple ID signed in to Xcode
(Settings → Accounts) only when that profile has to be renewed: after a new capability, or
once it expires. To install it on a new Mac, run
`cd app/ios && MATCH_GIT_URL=https://github.com/jnnabugwu/steady-certificates.git bundle exec fastlane match appstore --readonly`.
Use `--force` instead after adding a capability to the App ID.

## Optional: an approval gate on `release`

To require a confirmation before `release` runs (protection against a misclick), create a
GitHub Environment (Settings → Environments → `app-store`) with yourself as a required
reviewer, and add `environment: app-store` to the job in `ship-ios.yml`. The run then pauses
until you approve it.

## Not covered yet

- **macOS.** The Mac target isn't built or uploaded. It needs its own match type
  (`bundle exec fastlane match appstore --platform macos`) and a `mac` platform block in the
  Fastfile.
- **The CloudKit production schema deploy** (`docs/cloudkit_schema.md`) stays a manual step
  in CloudKit Console.
