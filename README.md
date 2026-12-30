# Steady

A calm weekly check-in and food log for iPhone.
[On the App Store](https://apps.apple.com/us/app/steady-calorie-check-in/id6826394186), iOS 17 or later.

You make one small promise for the week. Each evening Steady asks how it went, and your answer
adds a stone to the week's stack. There are no streaks, no red X's and no calorie targets: a
missed day is just information. A tortoise named Charles carries the stones.

## What it does

**Free**

- **Check-in:** kept it, partly or not today, in one tap or from the lock screen.
- **Food log:** scan a barcode, read a Nutrition Facts label, search, or add by hand. Save foods
  and meals to log again.
- **Your week:** calories eaten and burned, steps and weight from Apple Health.
- **Workout week:** plan up to five workouts, matched to the ones Apple Health recorded.
- **Craving support:** a short guided check-in, kept on the iPhone.
- **Sharing and export:** a picture or a dance video of the week, and your data as CSV or JSON.
- **Groups** *(next release)*: up to eight friends see each other's stones. Never food, weight,
  Health data or a skipped day.

**With the subscription**

- **Food estimates** from a photo or a description. You check every item before it's saved.
- **Charles, an AI coach:** chat, and a five-minute look back at last week. He never sets calorie
  targets, weight goals or diets.

What changed in each version, and what's next: [`docs/ROADMAP.md`](docs/ROADMAP.md).

## Where your data goes

There's no sign-up, email or password.

| Data | Where it lives |
| --- | --- |
| Check-ins and Cal AI imports | On the device, synced through your own iCloud |
| Food and weight you log | Apple Health |
| Steps, energy and workouts | Read live from Apple Health, never stored in iCloud |
| Cravings, coach chats, the promise, the workout plan, saved foods | On the iPhone only |
| Coach messages and food estimates | Sent through Steady's server to Anthropic's Claude, after you agree. Steady's server keeps no copy; Anthropic normally deletes it within 30 days |
| Group names, stones and waves | Steady's server, only if you join a group. Deletable in Settings |

"On the iPhone only" includes your own device backup. The full policy, with barcode lookups and
usage events, is in [`docs/PRIVACY.md`](docs/PRIVACY.md).

## How it's built

| Part | Choice |
| --- | --- |
| App | Flutter, with thin Swift channels for Apple's APIs |
| State and DI | Riverpod with code generation |
| Routing | `go_router` with typed routes |
| UI | `shadcn_flutter` and Steady's own `ui_kit`, no Material |
| Storage and sync | SwiftData with CloudKit; JSON files for what stays on the phone |
| Health | HealthKit |
| Coach and food estimates | Claude Opus 5.5, through Steady's server |
| Server | [`jnnabugwu/steady-backend`](https://github.com/jnnabugwu/steady-backend): TypeScript on Vercel. Coach and estimate requests are checked with App Attest |
| Subscription | RevenueCat over StoreKit 2 |
| Usage events | PostHog: anonymous, with a switch in Settings |

The macOS target is still in the repo but parked: it isn't released or built in CI.

### Layout

```text
steady/
├── app/              # The Flutter app: routes, wiring, Today, native iOS code
├── features/         # One folder per feature, each split into packages
├── packages/shared/  # Design system, failures, analytics, daily metrics, server client
├── packages_native/  # SwiftData store, and the planned notes search
├── scripts/          # Test, analyze, codegen and release scripts
└── docs/
```

Each feature has `domain`, `data` and usually `presentation` packages. A feature may depend on
another feature's `domain`, never its `data` or `presentation`. Only `app/` sees everything.

## Getting started

You need a Mac with Xcode and Flutter 3.47.9, the version CI uses. There's no `melos`: packages use
plain path dependencies, and generated files are committed.

```sh
cd app
flutter pub get
flutter run
```

It runs without any keys. The coach, food estimates and purchases stay off until a build has the
server's address and a RevenueCat key ([`docs/ios_release.md`](docs/ios_release.md)).

Before you push, from the repo root:

```sh
scripts/test.sh --base origin/main      # changed packages and everything that depends on them
scripts/analyze.sh --base origin/main
```

After changing a `freezed` or `riverpod` class, run `scripts/codegen.sh <package path>` and commit
the result. Picture tests (goldens) only compare on a Mac.

## Docs

- [`CLAUDE.md`](CLAUDE.md): the architecture reference and the conventions to follow.
- [`docs/steady_product_overview.md`](docs/steady_product_overview.md): product goals and design.
- [`docs/technical_decisions.md`](docs/technical_decisions.md): what was decided, and why.
- [`docs/riverpod.md`](docs/riverpod.md) and [`docs/ux_practices.md`](docs/ux_practices.md): state
  management and UI conventions.
- [`docs/ios_release.md`](docs/ios_release.md) and [`docs/testflight.md`](docs/testflight.md):
  building, testing and releasing.
