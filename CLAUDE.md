# CLAUDE.md — Steady (Architecture Reference)

> Product context, goals, and design tokens live in `docs/steady_product_overview.md` —
> read that first for the "why." This doc is the "how": stack, monorepo shape, and the
> conventions to follow when writing code here.
>
> This doc adapts two sources rather than following either one directly: a Flutter
> monorepo starter template (multi-app + Firestore + optional FastAPI) and Very Good
> Ventures' [Feature-First Clean Architecture](https://verygood.ventures/blog/feature-first-clean-architecture/)
> pattern. Neither maps onto Steady exactly — Steady is **one app, two platform targets**
> (not two separate apps), and persistence/sync is **SwiftData + CloudKit** (not
> Firestore). Where this doc departs from those sources, §12 explains why.

---

## 1. Stack

- **The Mac is parked (2026-10-27).** Steady is scoped and shipped as an iPhone app. The
  macOS target stays in the repo but isn't released or built in CI, and new features need
  no Mac code path or Mac caveat. Where this doc still describes the Mac, that's how the
  code is today, not a requirement for new work. Decision record:
  `docs/technical_decisions.md`, "The Mac is parked".
- **Flutter** — one app, two platform targets (iOS + macOS), sharing one Dart codebase
  and one set of feature packages. Not two apps like the generic starter template — there's
  one product here, just two places it runs.
- **SwiftData (CloudKit-backed)** — local persistence, cross-device sync, **and auth** —
  scoped to a single user's private iCloud container. This is the whole auth story: no
  separate login system, no password, no session token. Apple ID *is* the account.
  **Groups are the one exception (#416, 1.4.0):** someone who agrees and joins one has a member on
  Steady's server, a name they choose and a random ID, with a secret in the Keychain and still no
  sign-up, email or password (§5, "Groups"; §7). (The coach proxy verifies that a
  request comes from the genuine app, with App Attest, not who the person is; §11.)
- **HealthKit — iOS only.** Accessed via platform channels (Dart ↔ Swift) on the iPhone.
  The Mac has no Health data: `HKHealthStore.isHealthDataAvailable()` returns false on
  macOS. Health values are read live and never stored in the synced store (App Store
  guideline 5.1.3; `docs/technical_decisions.md`, "Health data stays on the iPhone").
  **Two writes, nothing else:** a weight logged on the Log weight screen (`LogWeightModule`,
  metrics, from Today: the weight card, or its own card with no recent reading; `/weight`)
  is saved to Health as body mass; and food the person saves in Steady (#199, for the food
  log, #200/#202; no screen calls it yet) is saved through
  `HealthKitRepository.saveFoodEntries` as one dietary energy sample per item, plus a
  protein, carbohydrates and fat sample for each macro it has, all carrying `SteadyEntryId`,
  `SteadyMealId`, `SteadyRevision` (new each save, so read-back never joins a macro left from
  an earlier save), `HKMetadataKeyWasUserEntered` and, for a confirmed estimate,
  `SteadyEstimated`; a food logged from a saved meal also carries `SteadyMealName` and
  `SteadyMealTemplateId` (My meals, #367). Only values the person saved, checked first (kcal 1–5,000, grams
  0–1,000, a time from the start of yesterday to now; `validateHealthFoodEntries`). Health
  is the food log: Steady keeps no copy of an entry. `docs/technical_decisions.md`,
  "Logging weight writes it to Apple Health" and "Voice food logging writes to Apple Health,
  and is paid".
  **Workouts are read, never written** (#290): `HealthKitRepository.workoutsBetween` and
  `recordedWorkoutTypes(since:)` return `HealthWorkout`s (a stable activity-type code, start, end,
  duration, active energy if recorded, source name; unmapped types are `other`, never dropped),
  read live like steps and never stored. `requestAuthorization` reads them with the rest;
  `authorizationStatus` leaves them out on purpose, so people who already answered aren't shown
  "Connect Apple Health" again, and `requestWorkoutAccess` (`HealthAccessController`) asks for
  workouts alone.
  Workouts are not part of the coach's week context, and if they ever are, that changes
  what's sent (§7, §11), `docs/PRIVACY.md` and the App Privacy answers first (§7, "The
  workout plan"; `docs/technical_decisions.md`, "A workout week").
  The permission sheet is never shown at launch. Three calls show it, each from a screen
  that says why: `requestHealthAccess` (`app/lib/health_access.dart`) asks to read, from
  onboarding's screen 4, Settings → Apple Health, Today's "Connect Apple Health" and the
  Cal AI card; `requestWeightWriteAccess` asks to write weight (and to read weight, so the
  saved reading shows), from the Log weight screen's first save (`LogWeightController`,
  `metrics_presentation`); `requestFoodWriteAccess` (`HealthAccessController`,
  `app/lib/health_access.dart`) asks to write and read dietary energy, protein,
  carbohydrates and fat, all four together, on the first save of food.
  Launch and resume call `refreshHealthData`, which re-reads Health only once the sheet
  has been shown (`requested`).
- **The coach's model: hosted Claude (decided 2026-10-30).** The coach's sessions run on the
  iPhone, where its context lives: Health data (iOS only, above) and craving check-ins
  (device-only, §7). Its replies come from Claude Opus 5.5 (`claude-opus-5-5`) through the
  Anthropic API, reached only through Steady's own thin proxy on Vercel, which lives in its
  own repo, **`jnnabugwu/steady-backend`** (§12), holds the API key, verifies App Attest and
  owns the system prompt. Hosted only: the Foundation Models path is gone. The proxy is
  deployed (Production), the app side (`HostedCoachModel`), the App Attest client (#150) and
  consent (#153) are built, the guardrail eval passes (#154), and it's been verified on a
  physical iPhone in an internal TestFlight build, and it's on the App Store, paid, since
  1.1.0. Its App Privacy answers were entered in App Store Connect on 2026-12-12 (§11). The
  Mac has no coach. Decision record:
  `docs/technical_decisions.md`, "The coach uses a hosted model".
- **`pdfrx_engine`** — pure-Dart PDF text extraction, used directly in `pdf_import_data`
  for parsing Cal AI exports. **No backend for parsing.** Validated against real exports:
  8/8 days parsed correctly on the short reference file, 36 food entries, all four known daily
  calorie totals matched exactly, multi-line wrapped food names reassembled correctly.
  See §6 for why the parsing algorithm differs from the original PyMuPDF-based design.
- **go_router**, with **`go_router_builder` / `@TypedGoRoute`** — typed, class-based routes
  are **required** here, not optional like the generic starter's "reach for it when routes
  get non-trivial" call. Reason: links into a specific day (`/checkin/<date>`, e.g. from
  a share card or a future widget or shortcut) need typed, date-carrying route data that
  resolves correctly from a cold start, and typed routes make route params
  compile-checked instead of hand-parsed strings (see §5).
- **Riverpod (code generation)** — `flutter_riverpod` + `riverpod_annotation` /
  `riverpod_generator`, for both DI and state management. Replaces the earlier
  `get_it` + Bloc plan before any screen was written; see §4, §9 and
  `docs/technical_decisions.md`.
- **freezed** — immutable value classes for domain entities (`DailyMetric`,
  `ParsedDay`, `ParsedFoodEntry`, `WeeklyBucket`). `Result` and `Failure` stay
  hand-written (§9).
- **`shadcn_flutter`** — the app shell (`ShadcnApp.router` in `app/lib/main.dart`), the
  design system in `packages/shared/ui_kit` (`steadyTheme` is a `shadcn_flutter`
  `ThemeData`), and every feature screen. Never Material
  (`app/test/architecture_test.dart` fails on it). See §5, "App shell".
- **RevenueCat (`purchases_flutter` 11.0.3, StoreKit 2) — the coach's subscription, iPhone
  only (#179).** Only `features/subscription/subscription_data` imports it; everything else
  reads `subscription_domain`. Anonymous RevenueCat IDs, no sign-in, no attribution IDs or
  customer attributes. The key comes from `--dart-define=REVENUECAT_API_KEY`; without a usable
  one every call is `SubscriptionNotConfiguredFailure` and the SDK is never touched. No
  `purchases_ui_flutter`: the paywall is Steady's own shadcn screen. Nothing about the
  subscription is stored by Steady, and the proxy checks Apple's signed transaction itself
  (#182). Decision record: `docs/technical_decisions.md`, "The coach is paid; everything on the
  phone is free".
- **`camera` (0.12.x) and `image` (4.x) — Snap a photo, iPhone only (#230).** Only
  `food_log_presentation`'s `PluginFoodCamera` imports `camera` (the back camera, no audio,
  flash off), behind the `FoodCamera` interface; only `food_log_data` imports `image`, for
  the shrink. The camera permission is asked natively first, and the photo library is the
  system picker (no permission), both on `steady/food_photo` (§8). No `image_picker`: the
  native `PHPickerViewController` hands back an upright JPEG through ImageIO, which reads
  HEIC (the `image` package doesn't).
- **PostHog (`posthog_flutter`) — App Store and TestFlight installs.** Anonymous usage events, from
  a fixed list in `packages/shared/analytics` (`AnalyticsEvent`): names plus labels,
  yes/nos or counts, never a Health value, craving or coach text. Features record through
  `analyticsProvider` (a no-op unless the app binds it). Screens (`$screen`, by route
  template, `app/lib/screen_tracking.dart`) and named button taps (`AnalyticsButton`,
  recorded where `app_router.dart` wires each callback) are events too, from 1.1.2. `app/lib/usage_sharing.dart` sets
  PostHog up only when the build has a key (`--dart-define=POSTHOG_KEY`) and the install's
  source is known (App Store, TestFlight or debug), checked at runtime (`steady/install`).
  A purchase that doesn't end subscribed (`purchase_not_finished`), how a food estimate ends
  (`food_estimate_started`, `food_estimate_finished`) and a tapped notification
  (`notification_opened`) are events too, from 1.4.1.
  On by default, with a switch in Settings → Usage sharing. No session replay. A new event
  goes in `AnalyticsEvent`, and in `docs/PRIVACY.md`'s list. Decision record:
  `docs/technical_decisions.md`, "Usage events from App Store builds too".

---

## 2. Monorepo layout

One Flutter app in `app/`; everything else is a package. `ls features packages/shared
packages_native` is the map, and `app/test/architecture_test.dart` holds the boundaries.

- `features/<name>/<name>_domain|_data|_presentation`: FFCA layers (§3). Feature
  `_presentation` packages never import the router; `app/lib/app_router.dart` wires their
  callbacks (§5). Generated `*.g.dart` / `*.freezed.dart` are committed (§9).
- `packages/shared/*`: `ui_kit` (tokens, mascot, loading, boulders, stickers),
  `failures` (`Result`, `Failure`), `analytics` (`AnalyticsEvent`, the whole list of usage
  events), `daily_metrics_domain` / `daily_metrics_data` (the shared store, §7, §9),
  `steady_proxy` (transport for every proxy caller, §8, §11), `golden_testing`.
- `packages_native/*`: `daily_metrics_store` (SwiftData plugin), `RAGKitCore` (Swift
  package, no Flutter) and `rag_kit` (its bridge). iOS runner channels live in
  `app/ios/Runner/*Channel.swift` (§8).
- **iPhone only** (bound in `appProviderOverridesFor(isIOS: true)`, §9): coach, cravings,
  food_log, groups, onboarding, reminder, workouts, workout_reminder, subscription,
  dance_video, speech, health_sync. The Mac is parked (§1).
- **Headless** (domain + data only): `health_sync`, `speech`, `notes` (§3).
- `docs/`: `technical_decisions.md` (decision records), `PRIVACY.md` (change with what
  leaves the phone), `ROADMAP.md`, `BUILD_CHECKLIST.md`, `ios_release.md`, `testflight.md`.

**Before pushing code, run `scripts/test.sh --base origin/main` on the Mac** (decided
2026-12-25). It tests the changed packages and everything that depends on them, goldens
included; even every package takes about 3 minutes. Say in the PR what ran and what failed.
Never wave a failure through because `main` has it too: fix it first, or say so to Jordan.
Docs-only changes don't need it. A cloud session runs on Linux, where goldens skip: say in the
PR that they weren't compared.

Each `*_presentation` package that needs a repository declares its providers in
`lib/src/providers.dart` (§9): `checkin_presentation`, `coach_presentation` (the coach
store, the hosted model, the consent store behind `coachConsentGivenProvider` and the
context's sources, all bound on iOS only;
the sources
to the owning features' own repositories), `cravings_presentation`,
`metrics_presentation`, `onboarding_presentation` (bound on iOS only),
`pdf_import_presentation`, `reminder_presentation` and `subscription_presentation`
(both bound on iOS only), and `food_log_presentation` (the food log, the estimator, the
pending estimates, the saved foods and the consent store behind
`foodEstimateConsentGivenProvider`, all bound on iOS only) today. Generated files (`*.g.dart`,
`*.freezed.dart`) sit next to their sources and are committed (§9); the tree above
doesn't list them.

**Wiring feature packages in:** each `*_presentation` package depends on its own
`*_domain` via a local path dependency, and may depend on **another feature's `_domain`
only** (never another feature's `_data` or `_presentation`; `app/test/architecture_test.dart`
checks every pubspec). Shared packages under
`packages/shared/*` are allowed too: `checkin_presentation` depends on `failures` and
`ui_kit` (plus `shadcn_flutter`, for its widgets; §5, "App shell"):

```yaml
# features/coach/coach_presentation/pubspec.yaml
dependencies:
  coach_domain:
    path: ../coach_domain
  metrics_domain:               # coach reads metrics to reference in sessions
    path: ../../metrics/metrics_domain
  checkin_domain:                # coach reads check-in history the same way
    path: ../../checkin/checkin_domain
  cravings_domain:               # and the week's cravings (§11)
    path: ../../cravings/cravings_domain
  health_sync_domain:            # and the day's Health totals, read live on the iPhone
    path: ../../health_sync/health_sync_domain
  # no metrics_data, no checkin_data, no metrics_presentation — coach never sees
  # another feature's data layer or screens directly.
```

Don't reach for `melos` until this genuinely grows past what plain path dependencies can
comfortably manage — for the current feature count, it's more tooling to explain than it
buys.

---

## 3. Feature-First packaging (FFCA), and what's a "feature" here

Each feature owns its own `domain` / `data` / (optionally) `presentation` packages, per
[VGV's FFCA pattern](https://verygood.ventures/blog/feature-first-clean-architecture/).
Inside a feature, the same dependency rule as always: domain depends on nothing else in
the feature; data implements domain's repository interfaces; presentation depends on
domain only, never on data.

**Headless features** (`health_sync`, `speech`, and `notes` for now) have no `presentation`
package — just domain + data. `speech` is a feature rather than a shared package for the
same reasons as `health_sync`: it wraps an iPhone-only native channel, is bound on iOS only,
and has its own reason to change (moving to `SpeechAnalyzer`, iOS 26), while the screens that
use it (describing a meal, #202) belong to the features that own them. `notes` will grow a `notes_presentation` once the RAG import UI gets built (§8 of
the product doc); no structural change needed when that happens, just a new package.

**The test for what's a feature vs. what's shared:** if a concept has its own screen(s)
and its own reason to change independently — check-in status, the coach session, PDF
import — it's a feature. If it's a cross-cutting concern with no screen of its own — the
design tokens, a shared `Failure` type — it belongs in `packages/shared` instead.

**Why bother with this for a one-person app?** FFCA's stated payoff is as much about
coding agents as human teams — it gives every file exactly one legal home, decided by
naming convention rather than judgment. Since Claude Code is doing a large share of the
actual implementation here, across many separate sessions over time, that predictability
matters even without a multi-person team: a fresh agent session dropped into
`features/coach/coach_presentation/` can see from the pubspec alone that it's allowed to
read `metrics_domain`, `checkin_domain`, `cravings_domain` and `health_sync_domain` and
nothing else, without reasoning over the
whole repo first.

---

## 4. State management: Riverpod Notifiers, named after domain events

Full guide: `docs/riverpod.md`.

Use **Riverpod with code generation** (`@riverpod`). This replaced an earlier Bloc
mandate before any screen existed, so no Blocs were ever written (`architecture_test.dart` rejects `bloc`,
`flutter_bloc` and `get_it`). The full decision record (D1–D6) is in
`docs/technical_decisions.md`; the migration steps are in
`docs/freezed_riverpod_migration.md`.

**The rule Bloc used to enforce, kept: one public Notifier method per domain event.**
The original Bloc argument still holds. `CheckInLogged` / `CheckInPartial` /
`CheckInSkipped` are the product doc's own vocabulary, and this codebase is built across
many disconnected Claude Code sessions, so a future session needs to find that
vocabulary by grep. In Riverpod, the domain event is the method:

- Name each public Notifier method after the domain event it represents
  (`logCheckIn(CheckInStatus.partial)`), not after a UI gesture (`onPartialTapped`) or
  a generic setter (`setStatus`).
- Each method's doc comment names the event, e.g.
  `/// Domain event: CheckInLogged / CheckInPartial / CheckInSkipped.`
- Want Bloc's `onTransition` log back? Add a `ProviderObserver` at the app root. Don't
  rebuild event classes.

**Shape per screen:**

- Async, repository-backed state: an `AsyncNotifier` (`@riverpod class ... extends
  _$...` with `Future<T> build(...)`). `AsyncValue` covers loading/data/error, so there's
  no hand-written `status` enum or `copyWith` state class.
- Exception: a multi-step flow whose steps fail *differently* may use a hand-written
  sealed state instead. `PdfImportState` is the one case so far: a failed parse sends the
  user back to pick a file, but a failed commit keeps the preview on screen for a retry,
  which `AsyncValue` can only express through error-with-retained-value combinations.
  Failures in it are still typed `Failure`s translated from `Result`.
- Per-entity screens are **families**: `checkInControllerProvider(date)`. Normalize
  `DateTime` arguments to midnight first, or the same day at two times becomes two
  providers.
- Pure local UI state that never becomes a domain event (a typing indicator, a sheet's
  open/closed flag): a small `@riverpod` Notifier or plain `StatefulWidget` state. If it
  never talks to a repository, it doesn't need ceremony.
- Repository calls happen directly from the Notifier for simple passthrough. Add a
  usecase layer only when combining multiple repositories or when there's real logic
  (e.g. "don't let the Friday coach session start if fewer than 4 of 7 days have any
  check-in status at all").

**`Result` → `AsyncValue`:** repositories keep returning `Result<T>` (§9). The Notifier
translates at the boundary: `Ok` becomes data, and `Err` throws or wraps its `Failure`,
so `AsyncValue.error` always carries a typed `Failure` the UI can `switch` on:

```dart
// features/checkin/checkin_presentation/lib/src/check_in_controller.dart (doc comments trimmed)
Duration? _retryUnlessFailure(int retryCount, Object error) =>
    error is Failure ? null : ProviderContainer.defaultRetry(retryCount, error);

@Riverpod(retry: _retryUnlessFailure)
class CheckInController extends _$CheckInController {
  @override
  Future<CheckInStatus?> build(DateTime date) async {
    final result = await ref.watch(checkInRepositoryProvider).getStatus(date);
    return switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
  }

  /// Domain event: CheckInLogged / CheckInPartial / CheckInSkipped.
  Future<void> logCheckIn(CheckInStatus status) async {
    if (!ref.mounted || state.isLoading) return;
    state = const AsyncLoading();
    final result = await ref
        .read(checkInRepositoryProvider)
        .logCheckIn(date, status);
    if (!ref.mounted) return;
    state = switch (result) {
      Ok() => AsyncData(status),
      Err(:final failure) => AsyncError(failure, StackTrace.current),
    };
  }
}
```

Conventions in that controller (and its screen) that new repository-backed controllers
copy:

- **`retry` that skips `Failure`.** Riverpod 3 retries a provider whose `build` throws.
  The default (`ProviderContainer.defaultRetry`, riverpod 3.4.3) allows up to 10
  retries, backing off from 200 ms and doubling to a 6.4 s cap, about 38 s in total,
  and the provider stays `AsyncLoading` the whole time. A `Failure` has already been
  mapped at the `_data` boundary (§9), so `_retryUnlessFailure` returns `null` for it
  and the UI gets `AsyncError` immediately. Any other error keeps the default retry.
- **`if (!ref.mounted) return;` after every `await`** in a Notifier method, before
  writing `state`. The controller is an auto-dispose family, so it can be disposed
  while the repository call is in flight (e.g. the screen pops).
- **A write is ignored while loading or unmounted:** `logCheckIn` starts with
  `if (!ref.mounted || state.isLoading) return;`, so rapid taps (or a tap during the
  initial read) can't start concurrent writes.
- **Error copy is operation-neutral** (`Something went wrong: <failure.message>`): one
  `AsyncError` state covers both a failed read and a failed write.

`docs/riverpod.md` covers these conventions in depth.

**Provider lifetimes are decided per provider, not by default:**

| Provider | Lifetime | Why |
| --- | --- | --- |
| `dailyMetricRepositoryProvider` | `keepAlive: true` | The shared store. Disposing it loses in-memory data and breaks the shared-store invariant (§9). |
| Feature repository providers (checkin, metrics, pdf_import, onboarding), overridden in `appProviderOverrides` | `keepAlive: true` | Cheap, stateless, recreating them gains nothing. |
| `onboardingSupportAvailableProvider` (declared in `app/lib/providers.dart`; `true` on iOS only) | `keepAlive: true` | A constant for the app's lifetime. `false` means onboarding never shows and its repository is never read. |
| `healthKitRepositoryProvider` (declared directly in `app/lib/providers.dart`; `null` except on iOS) | `keepAlive: true` | Same reason: cheap and stateless. `health_sync` is headless, so the app layer declares it (§9). |
| `speechRecognizerProvider` (declared directly in `app/lib/providers.dart`; `null` except on iOS) | `keepAlive: true` | It holds the one session that may be listening, so a second instance can't leave the microphone on. `speech` is headless (§9). |
| Per-entity controllers (`checkInControllerProvider(date)`) | auto-dispose (default) | One per day; freed when the screen pops, so a provider doesn't pile up per date visited. |
| Screen controllers (weekly view, etc.) | auto-dispose (default) | Screen-scoped. |
| `appAttestProvider`, `appAttestKeyStoreProvider` and `steadyProxyClientProvider` (declared in `app/lib/providers.dart`; bound on iOS only) | `keepAlive: true` | One `SteadyProxyClient` per install, for every proxy caller: they share the App Attest key, and the client keeps one request in flight across them (§11). |
| `foodLogRepositoryProvider`, `foodEstimatorProvider`, `pendingEstimateRepositoryProvider`, `labelReaderProvider` (#239), `barcodeScannerProvider` and `productLookupProvider` (#238), `foodSearchProvider` (#285), `mealRepositoryProvider` (#367) and `foodLogSupportAvailableProvider` (`food_log_presentation`; bound on iOS only) | `keepAlive: true` | Cheap; the pending-estimate file store owns the queue that serialises its writes, and support is a constant for the app's lifetime. |
| `foodEstimateConsentRepositoryProvider` (`food_log_presentation`; bound on iOS only) | `keepAlive: true` | The file store owns the queue that serialises its writes. |
| `foodEstimateConsentGivenProvider` (the `FoodEstimateConsentGiven` AsyncNotifier, `food_log_presentation`) | `keepAlive: true` | The one consent answer every estimate checks (§5, "Food estimates"); a settled `true` for the current consent version is the only yes (`isFoodEstimateConsentGiven`). Its own answer, never the coach's. |
| `groupsSupportAvailableProvider`, `groupsClientProvider`, `groupsMemberRepositoryProvider`, `groupsRepositoryProvider`, `groupsManageRepositoryProvider`, `groupsNoticesProvider` (which notices were read, in memory), `groupsConsentRepositoryProvider` and `groupsConsentGivenProvider` (`groups_presentation`; bound on iOS only) | `keepAlive: true` | Each repository runs its changes one at a time, so two taps can't make two members, or two looks two invite codes; the consent is the one answer every groups request checks (§5, "Groups"). |
| `groupsWeekRepositoryProvider`, `groupsWeekNotesStoreProvider`, `groupsCheckInRepositoryProvider`, `groupsWeekSyncProvider`, `groupWavesProvider`, `sentWavesProvider` and `lastGroupWeeksProvider` (`groups_presentation`; the first three bound on iOS only) | `keepAlive: true` | App-scoped: the sync runs one at a time, Today and the group share the waves, and the last loaded week outlives its screen, in memory only. `groupWeekProvider(groupId)` is an auto-dispose family. |
| `waveNotificationsProvider`, `waveNotificationSettingsRepositoryProvider`, `groupsPushRepositoryProvider` and `waveNotificationsSyncProvider` (`groups_presentation`; bound on iOS only) | `keepAlive: true` | App-scoped, like the reminder's: the channel holds the listener for taps, and the sync runs one at a time (#414). |
| `subscriptionRepositoryProvider` and `subscriptionSupportAvailableProvider` (`subscription_presentation`; bound on iOS only) | `keepAlive: true` | The repository owns RevenueCat's one-time setup; support is a constant for the app's lifetime. |
| `subscriptionStatusControllerProvider` (`subscription_presentation`) | `keepAlive: true` | App-scoped, like the consent answer: the paywall, Talk to Charles, the nudge's way in and Settings all read it; `SteadyApp` re-reads it on every resume. A failed purchase or restore returns its `Result` and leaves the state as it was. |
| `reminderSyncProvider`, `reminderSchedulerProvider` and the reminder's other providers (`reminder_presentation`; bound on iOS only) | `keepAlive: true` | App-scoped: the sync runs one at a time and the scheduler holds the channel's listener for answers. |
| `workoutsRepositoryProvider`, `workoutsSupportAvailableProvider`, `workoutsHealthKitRepositoryProvider` and `workoutTypesReaderProvider` (`workouts_presentation`; bound on iOS only), `workoutsControllerProvider` | `keepAlive: true` | Same reasoning as the reminder's: cheap, and the file store owns the queue that serialises its writes. `workoutWeekStateProvider(day)` and the screens' providers are auto-dispose; families are never `keepAlive`. |
| `workoutSetupDismissalProvider` (Today's invite, "Not now") and `workoutQuestionDismissalsProvider` (the card's "Not today") | `keepAlive: true` | In memory only, like "Not tonight": they outlive Today's rebuilds, and a relaunch asks again. |
| `coachNudgeDismissalProvider` ("Not tonight") | `keepAlive: true` | Holds the day the nudge was dismissed; it has to outlive Today's rebuilds. In memory only, so a relaunch shows the nudge again. |
| `coachConsentGivenProvider` (the `CoachConsentGiven` AsyncNotifier) | `keepAlive: true` | The one consent answer every coach request checks (§11); a settled `true` for the current consent version is the only yes (`isCoachConsentGiven`). |
| `coachSessionControllerProvider(kind, sessionId)` | auto-dispose family, plus a `KeepAliveLink` while `endCoachSession` runs | Keyed by a fresh id per opening, so a session still writing its summary after its screen closed is never reused; the link is closed in `finally`. |
| `routerProvider` (`app/lib/app_router.dart`) | `keepAlive: true` | Rebuilding the `GoRouter` would reset navigation state (§5). |
| `analyticsProvider` (`packages/shared/analytics`), `postHogAnalyticsProvider` and `usageSharingControllerProvider` (`app/lib/usage_sharing.dart`) | `keepAlive: true` | App-scoped: the PostHog sink holds the SDK's setup and the events waiting on it (§1). |

Never mark a **family** `keepAlive`. Every argument value would live forever. If a family
needs to survive briefly, use `ref.keepAlive()` and close the `KeepAliveLink` in a
`finally` or timer.

---

## 5. Routing: typed go_router routes + callback injection, for deep linking

The routes are in `app/lib/app_router.dart` (`@TypedGoRoute`, `routerProvider`, keepAlive);
`app/test/app_router_test.dart` covers deep links. This section keeps only the rules the code
can't show. Screens, copy and layout are in the `*_presentation` packages and their tests.

**Rules for routes and callbacks**

- **Typed routes are required.** A link into a day has to resolve from a cold start
  (`CheckInRoute(date)` at `/checkin/yyyy-MM-dd`; the date's time or offset is ignored, a
  malformed one redirects home). A new route that carries data gets typed parameters.
- **Features never import the router or another feature's routes.** A `*_presentation` Module
  takes typed callbacks; `app_router.dart` wires them and records the usage event
  (`_tapped(context, AnalyticsButton.x)`). The repository isn't a constructor argument: the
  Module reads its feature's provider (§9).
- A route that needs a provider reads the container once in `build`
  (`ProviderScope.containerOf(context, listen: false)`). An `Err` with no UI to show it goes to
  `FlutterError.reportError`, not nowhere.
- iPhone-only routes redirect home where their `*SupportAvailableProvider` is `false` (the Mac).
- Keep `const ClassName(...)` constructors (§4). Don't add slow work before `runApp`: past 3
  seconds Flutter's engine hands an invite link back to Safari.

**Tabs.** `AppShellRoute` is a typed `StatefulShellRoute` laid out by `AppShell`. Branches:
Today `/`, Week `/week`, Groups `/groups`, Settings `/settings`. On the iPhone the tab bar shows
Today, Week, Groups and a + (the + sheet, `showAddSheet`), and Settings has no tab (the gears
go to it). The coach has no tab: Talk to Charles (`/coach`, nested under `HomeRoute`, over the
shell) is opened from the + sheet. Full-screen flows (`/craving`, `/import`, `/onboarding`,
`/subscribe`, `/coach-consent`, `/food/*`, `/recap`, `/notifications`, `/metrics/*`) sit on the
root navigator. A screen that scrolls under the tab bar pads by
`MediaQuery.paddingOf(context).bottom`; it doesn't wrap itself in a bottom `SafeArea`.

**Today (`/`).** `TodayScreen` only composes what each feature's `*_presentation` exports; a
slot that shows nothing is left out. It's one landscape with no cards, boxes, tiles or pills
(`SteadyFlatSections`, `SteadySectionTitle`, `SteadyRow`, `SteadyLink`): don't add one. **Any PR
that touches Today shows before and after screenshots** (`pr-screenshots` skill).

- "Today" is checkin's `checkInTodayProvider`; tests pin `checkInClockProvider`. `SteadyApp`
  refreshes it at local midnight and on resume.
- **One Health prompt, never two:** `todayHealthPromptProvider(day)` picks the Cal AI card, the
  tiles' "Connect Apple Health" pill or neither, and both read it. Screen 2's answer drives it;
  Today follows About me edits through `onboardingFoodTrackingProvider` (derive new
  answer-dependent things from that provider, not the repository).
- The Health nudge opens the Health app, never the permission sheet (HealthKit never says a
  read was denied; no data coming back is the sign).
- **Health is read live and never stored** for every metric screen, the weight chart, the recap
  and the Story card (§7). A day with nothing is a stub, never a zero; nothing is called a goal,
  a miss, a streak or "extra".
- The week is Friday to Thursday (`weekStartFor`). Averages leave out days with no value and
  today.
- **Year and All (#529)** on the four metric screens read `healthWeighInsProvider` and
  `healthHistoryProvider`, never `healthDayTotalsProvider`, which reads every type for every day;
  invalidate all three together. Unlike Week and Month, they wait for Health and show an error when
  it fails, since an average over some of the days would look real. A day with nothing is left out
  of every average, never 0, and so is today (#531; Weight counts today's weigh-in).
- **The calorie calculator (`/week/calculator`, #532)** is the only place Steady gives a calorie
  number. Nothing entered, nor the range, leaves the widget's state: no provider, store, route,
  usage event (they count opens and answers, never whether there was a range), export or coach context, and it never shows beside what someone ate. A range to stay
  around a weight only, never to lose; none under 18, pregnant or breastfeeding, or under a BMI of 18.5.
- The weekly recap (`/recap`) opens Friday and Saturday only (`isRecapDay`).
- **The notification center (`/notifications`)** lists what happened, never what to do:
  check-in, workout, reminder and Health prompts never go in. It keeps no history
  (`steadyNotifications` derives each item from what its feature knows). The bell's mark is a
  small tan stone, never a number or red. A new kind of item is a `SteadyNotification` with a
  stable `id` that holds no name.
- **Workouts:** the plan card and the setup invite never show together; "Not today" is
  in memory only; logging a workout by hand writes no calories and nothing to Apple Health and
  says "Apple Health already has one" before a double count. Plan item ids come from
  `newPlanItemId` only, never from a name or a type. Workout type names come from
  `workoutTypeName`. The plan is 1 to 7 a week; what's counted isn't capped. With no question
  due, a recorded type that counts toward nothing is asked about (`WorkoutTypeQuestion`), and a
  plan item named like a Health type is linked to it by itself (`WorkoutsData.withPlan`).
- **Workout plans (#556, planned for 1.4.2, not built):** only plans people already have; Steady
  never writes, changes or judges one. Reading one (photo, PDF, pasted text, voice) is paid and will
  go through the paywall, then its own consent; typing one in, editing, following and logging are
  free. Finishing a workout offers today's stone and never places it. This time and last time are
  shown with no celebration. Bump `PlanReadingConsent.currentVersion` (`workouts_domain`) when what's
  sent changes.
- **Onboarding's screen 10** also asks "How's today going so far?" (#512, `OnboardingCheckIn`):
  optional, saved through Today's own `CheckInController`; that evening's reminder still comes
  (`ReminderSettings.askAgainOn`) until they answer.
- Announcements ship with the release (no server): how to add one is documented at
  the top of `app/lib/announcements.dart`. The quote of the day is a pure function of the date, calm, and
  never about weight, dieting or grinding.

**Share cards.** The Story card (1080×1920) and its dance video are drawn on the phone. The
dance is a looping MP4 from `renderDanceVideo`; Reduce Motion or no encoder (the Mac) gives
the still card. Stickers are **paused** (2026-12-15): nothing opens the sticker sheet, but the
code stays. Left off any shared picture on purpose: weight, cravings, coach text, streaks,
"missed". Dance with Charles is in Share your week only.

**First launch (`/onboarding`).** Everyone sees it once. `SteadyApp` decides once per launch
with `OnboardingLaunchCheck`; it shows only if the initial route is `/`, the record says not
completed (unreadable counts as done; a slow or failed read means not this launch) and Today
is still on screen. The first frame never waits. Nothing re-checks after that decision. The
module is callbacks-only (`OnboardingRoute` wires them). Screen 3's answer is never stored.
About me saves through `saveAboutMe` and never changes whether onboarding is done.

**The paywall and consent.** Every way into the coach goes through `_unlockCoach`: the paywall
while the store says no active subscription, then `_askCoachConsent` unless consent is given, so
consent always comes after subscribing. An unknown subscription answer (no store key, an
outage) never locks the coach: the proxy checks it itself (#182). A feature never sees the
consent route: its Module takes `onConsentRequested` and follows `coachConsentGivenProvider`.
TestFlight and App Review installs get "Continue free (test build)".

**Food estimates (`/food-consent`).** An estimate (photo or description) is paid and sends the
meal to Anthropic, with its own consent. **Every way into an estimate goes through
`unlockFoodEstimate`** (`app_router.dart`): the paywall, then the food consent unless
`foodEstimateConsentGivenProvider` says yes. Adding by hand, Read a label, Scan a barcode and
Search foods are free and never go through it. Bump `FoodEstimateConsent.currentVersion` when
what's sent changes.

**Logging food.** Rules, not the flow (the flow is `FoodLogFlow` and its tests):
- Health is the food log; Steady keeps no copy of an entry (§1). An item of 0 calories shows
  "No calories, so it isn't saved." and is left out: Steady never rounds a number up.
- Every estimate goes out under a `PendingEstimate`'s id (`PendingEstimate.estimateRequest`),
  so a retry, after a relaunch too, is one request to the proxy and counts once.
- Estimates run in the background (`PendingMeals`); a pending meal never counts in a total
  until it's reviewed. A meal the store can't record as reviewed still leaves Today and is
  never saved to Health twice (`hasLeft`). A "not food" answer or a failure never notifies;
  notifications are local, never a server push.
- The camera opens only after `unlockFoodEstimate` says yes. The permission is asked whenever
  iOS doesn't say allowed. Photos are shrunk, EXIF and GPS dropped, and live in caches only.
- A label reader never guesses: `parseNutritionLabel` leaves what it can't read `null`; its
  tests are real Vision output. A barcode's number goes to Open Food Facts with no account
  and no identifier, under a User-Agent naming Steady and the repo, never a person's address;
  `_prepared` values are never used. Search asks Open Food Facts only on submit, never as the
  person types (about 10 searches a minute allowed).
- Editing a saved food never changes past Health entries or a meal.
- Steady competes with other food trackers: no copy tells people to log elsewhere or that
  they needn't log here.
- New usage events: `food_logged`'s `method` and the button names are in `AnalyticsEvent`.

**Groups (`/groups-consent`).** Names and stones live on Steady's server only for people who
agree (§7, §12). Rules:
- The consent copy is `GroupsConsent` (`groups_domain`), the same facts as `docs/PRIVACY.md`,
  "Groups": change them together, and **bump `GroupsConsent.currentVersion` when what's sent,
  kept or shown changes materially** (and add an announcement with a new id and
  `GroupsConsent.changed`).
- The consent is read before every request and again right before it's sent. Only deleting
  works while Groups are off, and it clears the Keychain only after the server confirms.
- The member's secret never leaves `groups_data`. Creating a member sends the name and
  nothing else (never the subscription) through `SteadyProxyClient`; every other request is
  `GroupsClient.send(..., needsConsent: true)` unless it only deletes, with IDs and codes in
  the body, never the URL. Never log a push token.
- Trying again never makes a second member or group (`startGroup` isn't safe to repeat: read
  `myGroups` first). Opening an invite never turns off a working code; only "Make a new code"
  does. The limit's number is always the server's. A banned person is never offered Start or
  Join.
- Sync (`GroupsWeekSync`) sends the whole Friday to Thursday week. A skipped day is never
  sent. Health values, food, cravings, coach chats and the promise's words never go to a group.
- Friends' stacks show no total, no ranking, no "missed". Order: the person first, then by
  when they joined. Waves are one of the set lines or one sticker, never typed; a locked
  sticker is never shown or hinted at; an unknown `WaveExtra` is a plain wave. Stickers and
  wave words match steady-backend's `wave-extras.ts`: change both.
- An invite link's code never reaches a route location, screen name, log or error: `SteadyApp`
  takes the link before go_router (`didPushRouteInformation`). It never joins by itself.
- Usage events (`group_created`, `group_joined`, `sticker_unlocked`, `group_left`,
  `wave_sent`) never carry a name, code or ID. Groups aren't in the data export.
- Debug builds talk to Preview, where Groups are off: the first real check is TestFlight.

**App shell.** `main.dart` builds `ShadcnApp.router(theme: steadyTheme, ...)`. Screens use
shadcn only, never Material (`architecture_test.dart`); tests wrap in
`ShadcnApp(theme: steadyTheme)`. Decision record: `docs/technical_decisions.md`, "Feature
screens are shadcn-only".

**Colors and shape.** Screens read `context.steadyColors` and `context.steadyType`, never
`SteadyColors` or a `SteadyType` style (`theme_colors_test.dart` fails on it, and on `Color(0x…)`).
A painter takes its colors as arguments. Each color has a dark and a light value (text 4.5:1).
Light from 6:00 AM, dark from 6:00 PM unless Settings → Appearance says otherwise; tests are
always dark unless they bind `launchAppearanceProvider`, and pin `appearanceClockProvider`.
Shared pictures and the Dance camera sit in `SteadyAlwaysDark`. Corners are `SteadyRadii` (4, 8,
16, 32) only; dialogs are `SteadyAlertDialog`. A `ui_kit` golden runs in both looks.

**Loading.** Every wait shows `SteadyProgressBar` and, where content is coming, a
`SteadySkeleton` shaped like it: `SteadyLoading(loading:, label:, skeleton:, child:)`. Real
progress or an indeterminate bar, never a made-up percentage; nothing for the first 300 ms; a
refresh keeps the content. Rules and timing: `docs/ux_practices.md`.

**Boulders, Charles and stickers.** How a day went is a boulder's **size and grey, never a
color**; a day with no answer is a faint place, not a gap or a miss. The shape comes from the
date (`boulderSeed`): **don't touch the outlines or random numbers in `boulder.dart`**: it
redraws everyone's past. Friends' stone colors say who, never how a day went. **Charles's rule
(#517): he's glad you showed up, he never judges the answer, and he never looks sad.** The stones
never fall; no streak or weight imagery. After a saved check-in he reacts and says one line
(`checkInLine`), **the same for logged, partial and skipped**. On Today he's asleep 9 PM to 6 AM by
the clock (`isCharlesNight`), never by the dark look. **He never stops moving in the app, so tests
turn that off:** `charlesIdlesProvider` is `false` unless `main.dart` binds it; whatever he starts by
himself goes behind it and stops with Reduce Motion. He thinks beside a wait (`ThinkingCharles`) and
is calm once it's over: he never celebrates food. The Story card, film and stickers keep his calm
face. New stickers:
add an enum value and a function in `sticker_art.dart` (no image files or fonts).

---

## 6. PDF parsing: on-device, `pdfrx_engine`, token-lookahead

**Final decision: no backend for PDF parsing.** PDF parsing was the original backend's only
job, and it's now done entirely on-device in `pdf_import_data` via `pdfrx_engine` (pure Dart, no
Flutter widget dependency, no Xcode/native code involved). This was validated against
real Cal AI exports before being trusted: 8/8 days parsed correctly on the reference
short file, 36 food entries, all four known daily calorie totals matched exactly, and
multi-line wrapped food names reassembled correctly.

**Why the algorithm differs from the original PyMuPDF-based design:** the original port
assumed each table cell landed on its own line (true for PyMuPDF, the Python reference
implementation's extraction library). `pdfrx_engine` merges each table row onto a single
line instead — e.g. `Ground Turkey 780 96g 0g 48g 0g 0g 1440mg 3:11pm` as one line, not
nine. This broke the original line-count lookahead outright on first run (0 food
entries parsed). Two fixes were tried:

1. A whole-line regex (name-prefix + 8 trailing values, non-greedy capture).
2. **Token lookahead (chosen)** — split each line on whitespace, check whether the
   **last 8 tokens** match the expected pattern (bare int, 5× grams, 1× mg, 1× time);
   everything before that tail is the food name.

Token lookahead won on clarity, not need — it's the same lookahead shape the
already-validated algorithm used, just scoped to a line's trailing tokens instead of the
next N lines, so there's no new concept to reason about. It also avoids the regex
backtracking cost of searching for where the 8-value tail starts, though at Cal AI's
actual export sizes (a week or two in practice, a month at the outside) that performance
difference isn't the reason it was picked — both approaches validated identically.

**Known residual risk, applies either way:** `currentDate` and the pending-name buffer
reset per PDF page. If a single day's food list is long enough to spill across a page
boundary without Cal AI re-printing the date header on the continuation page, entries
after the break would be silently dropped. Not observed in either validated file — only
worth checking if a much longer daily log is ever imported than what's been tested.

**No auth system needed.** This was a live question — resolved: CloudKit already *is*
the auth story (see §1). Nothing in Steady shares one person's data with another person, so
there's no separate system to build here, now or foreseeably. The hosted coach (§11) sends a
session's data to Anthropic for the reply, with consent, but that needs app attestation
(App Attest), not user accounts.

---

## 7. Persistence & sync: SwiftData + CloudKit

The shared `DailyMetric` store is SwiftData in `packages_native/daily_metrics_store`, reached
through `SwiftDataDailyMetricRepository` (§8, §9). CloudKit sync is on only when Info.plist
`SteadyCloudKitEnabled` is true and `SteadyCloudKitContainer` names the container (otherwise
`cloudKitDatabase: .none`). Builds from Xcode use the development environment; TestFlight and
App Store builds use production, which needs the schema deployed first
(`docs/cloudkit_schema.md`). The interim `FileDailyMetricRepository` is a migration source only.

**Apple Health values never enter the synced store.** App Store 5.1.3(ii) bars personal health
information in iCloud. Steps, energy and dietary energy are read live from HealthKit on the
iPhone and applied in memory only (`mergeLiveHealth`; `BuildCoachWeekContext`), never written to
`DailyMetricRecord`, CloudKit or a file. The record's Health fields stay in the schema
(production CloudKit is additive-only) but hold only what a PDF import wrote. Calories eaten =
(Health, other apps) or, when that's empty, the import's value, plus (Health, Steady's own
entries) (`HealthDayTotals.caloriesEatenWith`). Food logged in Steady goes to Health itself (§1).
The Mac shows calories eaten (PDF) and check-ins only. Decision record: `docs/technical_decisions.md`,
"Health data stays on the iPhone (App Store 5.1.3)".

**What leaves the phone is a disclosure, not a storage change.** A hosted-coach reply sends
that reply's context to Steady's proxy and on to Anthropic (§11), only after consent (every
request checks `coachConsentGivenProvider`). Transcripts and summaries are stored only on the
iPhone; the proxy keeps no request or response bodies; nothing goes to Steady's CloudKit
container. Anthropic's retention terms (deleted within 30 days, no training without
permission, longer only if flagged or required by law) are in `docs/PRIVACY.md` and the consent
copy. **Change `docs/PRIVACY.md`, the App Privacy answers (`docs/testflight.md` §6) and the
consent version together whenever what leaves the phone changes.**

**Schema rules for CloudKit-backed `@Model`s** (every `_data` package): every attribute is
optional or has a default; no `@Attribute(.unique)`; relationships are optional and to-many
ones have an inverse. Same-day duplicates (no uniqueness) are merged on read: per field the
non-nil value of the most recently modified record, survivor saved, extras deleted. Conflicts
are plain last-writer-wins; there is no custom merge logic.

**iCloud is optional: a banner, not a gate.** Never block on the account status (App Review
5.1.1(v)); signed out, the app works and SwiftData keeps the data on the device.
`ICloudSyncBanner` re-checks on every foreground.

**Export (Settings → Export, `data_export`).** A local file the person shares, the one
loss-mitigation for the Apple ID (CloudKit has no separate backup). It covers daily metrics and
check-ins, and on the iPhone coach session summaries (not transcripts), saved foods, meals and
promises. `schemaVersion` marks each addition (now 5); bump it when the JSON changes. An export is
never partial: a failed read of the daily rows fails it. The one exception is coach history: an
unreadable `coach_sessions.json` makes `coachSessions` `null` (not `[]`, not absent) and the
screen says so. Cravings and Groups data are never exported.

**Device-only files (the rule).** Everything below is a JSON file in the iPhone's app support
directory (or the Keychain / native `UserDefaults` where noted): **never SwiftData or CloudKit,
never synced, left in the person's own device backup** (§1, 5.1.3(ii)), missing or corrupt
reads as empty/off unless noted, and the next write replaces it. The shape of each is in its
`File*Repository` in the owning `_data` package. Don't move any into the synced store.

- Cravings (`cravings_data`): health-adjacent; the coach reads them on the iPhone only, with
  consent (§11).
- Coach sessions, coach consent, food-estimate consent, groups consent: each consent is a
  separate answer holding the text version agreed to; only a settled `true` for the current
  version counts, so bumping a `currentVersion` asks everyone again. Withdrawing reads as "no"
  from its first line, before the file is deleted.
- Onboarding (unreadable counts as done), early coach user flag (decided once, never changed),
  weekly promise (≤80 chars per Friday–Thursday week; never sent to the coach; in the export),
  check-in reminder (with `askAgainOn`, the day of onboarding's check-in) and workout reminder settings (a lock-screen answer waits in native
  `UserDefaults` until Dart saves it; "Not today" is never kept; nothing is ever written as
  "skipped" on its own), announcements seen, notifications seen (ids only, the last 200),
  review-prompt asks, unlocked stickers, groups' week notes (random IDs, days, line IDs; never a
  name or a stone).
- Food: pending estimates (never a photo; a meal leaves when reviewed, discarded or 24 hours
  old; its id is the estimate's `requestId`), saved foods and meals (names unique; a meal's
  totals are worked out from its items; recents are never stored but read from Health), and a
  meal's photo in **caches, never backed up** (written to `.partial` first; deleted when the
  estimate comes back, the meal leaves or after a day).
- Workouts (`workouts.json`: plan and the workouts in it, links, "yes" answers, hand-logged
  workouts, and each set done from the plan (`WorkoutSession`, not in the export)): device-only;
  the recorded workouts are read live from Health and never stored; nothing is written to
  Health; none of it goes to the proxy, Anthropic or CloudKit. **Planned (#556):** the words of a
  plan someone asks Steady to read go to the proxy and Anthropic, after their own consent
  (`PlanReadingConsent`, a separate device-only answer); pictures, PDFs, recordings and logged sets
  never leave the iPhone. Usage events carry counts,
  yes/nos and fixed labels only (`AnalyticsEvent`, `docs/PRIVACY.md`, App Privacy: Fitness for
  Analytics, not linked, not tracking).
- **Logging a meal** writes each item to Health with `SteadyMealName` and
  `SteadyMealTemplateId` on every sample (both validated, 1 to 60 characters, never leave
  Health); renaming or deleting a meal never changes past entries. Meal usage events
  (`meal_saved`, `meal_logged`) carry no name or number.
- **Groups are the one exception:** names and stones are kept on Steady's server (§5, §12; Neon
  Postgres in steady-backend). The member's random ID and secret are one synchronizable
  **Keychain** item (never a file, `UserDefaults` or CloudKit; a Keychain error is a failure,
  never "no member", which would make a second one); invite codes of groups they run are a
  second item, forgotten when the member is deleted, the code is turned off, someone is removed
  or the group is left or lost. Wave-notification settings are device-only too (the switch and
  the push token the server may have).
- **Ask for a review** (`ReviewPrompt.stoneSaved`) only through Apple's prompt: after a
  check-in at 3 stones ever, 27 stones later, then never; never put a question of our own in
  front of it (App Review 5.6.1), never from a button.

**Sharing is share cards, not live data.** A rendered image handed to the system share sheet
(`share_plus`), built inside the owning feature, reading existing data through domain
repositories. The one thing that would change this: a feature where one user's data appears
inside another's app needs CloudKit's shared database, which SwiftData doesn't support (Core
Data or a hand-written layer). Read `docs/live_sharing_research.md` first.

---

## 8. Native companion packages

**`packages_native/RAGKitCore`** — standalone Swift Package backing the `notes` feature's
data layer (embeddings via `NLEmbedding`, chunk storage, cosine-similarity retrieval).
Zero Flutter dependency, unit-testable with `swift test` alone. `packages_native/rag_kit`
is the thin Flutter plugin bridging `notes_data` to it via MethodChannel — the bridge
does no logic of its own, just translation. Full design rationale in
`steady_product_overview.md` §8.

**`packages_native/daily_metrics_store`** — Flutter plugin (iOS + macOS,
`sharedDarwinSource`, Swift Package Manager) holding the SwiftData store for the shared
`DailyMetric` rows (§7). The Swift side is a thin full-row store (`get`, `range`, `put`,
`remove` on `yyyy-MM-dd` keys, plus the duplicate merge, which needs the records). Every
domain rule (partial-field merge, `clearFields`, normalization, validation) lives in
`SwiftDataDailyMetricRepository` in `daily_metrics_data`, unit-tested against a fake
channel; `app/integration_test/daily_metrics_store_test.dart` runs the same contract
against real SwiftData on a separate test store. Dependency direction:
`daily_metrics_data` → `daily_metrics_store`, which is what registers the plugin in the
app. The channel contract is documented in the plugin's `lib/daily_metrics_store.dart`.

**Device checks (`app/integration_test/`) on a physical iPhone need `--no-uninstall`.**
`flutter test` uninstalls the app after a device run by default, and an uninstall deletes
everything kept only on the phone (§7: cravings, coach history, onboarding, consent, the
reminder). Each file's header says so; a simulator is safe either way. A check that writes
the install's own files puts them back when it finishes (`reminder_time_screenshot_test.dart`).

**HealthKit platform channels** live directly in `app/ios/` runner-adjacent plugin code
(iOS only; there's no macOS HealthKit implementation, see §1) rather than as a separately
extracted Swift package — there's less shared logic to isolate there than with
`RAGKitCore` (mostly "call the native API, marshal the result"), so extracting it now
would be premature.

**The check-in reminder's native code** (#211) is `app/ios/Runner/CheckInReminderChannel.swift`
on `steady/checkin_reminder` (permission, one-off calendar triggers, the answers' category
and the answers waiting to be saved), runner-adjacent like HealthKit. Its notification-center
delegate is installed in `didFinishLaunchingWithOptions`, because an answer can launch Steady
in the background with no Flutter engine; it records the answer and Dart saves it on the next
run (`ReminderSync`, at launch, resume, after each check-in and on `answersArrived`). The Dart
side is `MethodChannelReminderScheduler` in `reminder_data`.

**The workout reminders' native code** (#295) is `app/ios/Runner/WorkoutReminderChannel.swift` on
`steady/workout_reminder` (`permission`, `requestPermission`, `schedule`, `pendingAnswers`,
`clearAnswers`, `openSettings`), runner-adjacent like the check-in reminder and separate from it:
its own channel, its own two categories (`steady.workoutReminder.morning`, no actions;
`steady.workoutReminder.evening`, "Yes, I did" / "Not today"), its own request prefix and pending
key. Its notification-center delegate (`SteadyWorkoutReminder.install()`, installed last, after
the food estimates' and the check-in reminder's) handles only those two categories and passes
everything else down the chain, so #211's and #231's handling is unchanged. It **adds** its
categories to the registered set (`getNotificationCategories`, then `setNotificationCategories`)
instead of replacing it, since the check-in reminder sets its own at launch. The Dart side is
`MethodChannelWorkoutReminderScheduler`. Which days get which notification is Dart's, a pure
function (`workoutReminderNotices`), rescheduled by `WorkoutReminderSync` at launch, resume, a
lock-screen answer and every change to the plan or a "yes" (`main.dart`). The app-layer API the
plan screens and onboarding call is `app/lib/workout_reminders.dart` (`setWorkoutReminders`; the
switches go through `changeWorkoutReminderSwitches` and `readWorkoutReminderSwitches`). A
lock-screen "yes", once saved (`workoutReminderSaveYesProvider`, `app/lib/providers.dart`), is a
`workout_answered` usage event (`yes: true`), as a Yes on Today's card is.

**Background estimates' native code** (#231) is `app/ios/Runner/FoodEstimateChannel.swift` on
`steady/food_estimates`, runner-adjacent like HealthKit: the notification permission (shared
with the check-in reminder, plus an "asked" flag), posting and withdrawing a meal's local
notification (`steady.foodEstimate.<mealId>`, category `steady.foodEstimateReady`), the taps
waiting to be opened, and `beginBackgroundTask` / `endBackgroundTask`. Its notification-center
delegate (`SteadyFoodEstimates.install()`, before the check-in reminder's) handles only its
own category and passes everything else to the delegate before it, so the reminder's answers
are unchanged. The Dart side is `MethodChannelFoodEstimateNotifications` and
`MethodChannelBackgroundWork` in `food_log_data`.

**Snap a photo's native code** (#230) is `app/ios/Runner/FoodPhotoChannel.swift` on
`steady/food_photo`, runner-adjacent like HealthKit: the camera permission (`AVCaptureDevice`,
asked natively because the `camera` plugin doesn't ask when iOS reports denied, plus the
"asked" flag), the system photo picker (`PHPickerViewController`, so no photo-library
permission; the pick comes back as an upright JPEG with no metadata, through ImageIO, which
reads HEIC) and marking a file excluded from backup. The camera itself is the `camera` plugin
(`PluginFoodCamera`, `food_log_presentation`). The Dart side is `MethodChannelFoodPhotoSource`
in `food_log_data`.

**Which notifications were tapped** is `SteadyNotificationOpens` (`AppDelegate.swift`) on
`steady/notification_opens`, for the `notification_opened` usage event: each notification delegate records
its own kind, kept in `UserDefaults` until Dart takes them (`app/lib/notification_opens.dart`). A new kind of
notification calls it too, and adds its name to `NotificationKind`; a test compares the two.

**Speech-to-text's native code** (#201) is `app/ios/Runner/SpeechChannel.swift` on
`steady/speech` and `steady/speech/events`, runner-adjacent like HealthKit. It checks
`supportsOnDeviceRecognition` before anything else, asks for the microphone and then speech
recognition only when `start` is first called, sets `requiresOnDeviceRecognition` on every
request (never Apple's servers), feeds the audio engine's buffers straight into the request
(nothing written to disk), and streams transcripts and a level for the meter. The audio
session is `.record` / `.measurement` with `.duckOthers`, active only while listening and
released with `.notifyOthersOnDeactivation`; a call, Siri, a route change or going to the
background ends a session as `interrupted`. The 3 s silence and 60 s limits are Dart's
(`MethodChannelSpeechRecognizer` in `speech_data`), where they're tested.

**Reading a label's native code** (#239) is `app/ios/Runner/LabelReaderChannel.swift` on
`steady/label_reader` (`read`), runner-adjacent like HealthKit: it asks for the camera
wherever it isn't `authorized` (iOS 27 can say "denied" before asking; `SteadyCamera`),
presents `UIImagePickerController` (camera, photo), and runs `VNRecognizeTextRequest`
(accurate, language correction, en-US) on the photo in memory. The photo is never written
to disk or the library, and is dropped once read; only the text and its boxes go to Dart
(`MethodChannelLabelReader`), which finds the numbers. `NSCameraUsageDescription` says so.

**Scanning a barcode's native code** (#238) is `app/ios/Runner/BarcodeScannerChannel.swift`
on `steady/barcode` (`scan`): `SteadyCamera` for the permission, then VisionKit's
`DataScannerViewController` (EAN-13, which covers UPC-A, and UPC-E), closed on the first code;
only its digits and symbology go to Dart (`MethodChannelBarcodeScanner`), which checks the
check digit, expands UPC-E and pads UPC-A to 13 (`normalizeBarcode`). An iPhone that can't run
the scanner answers `cameraUnavailable`. The lookup itself is Dart, over HTTPS.

**Groups' native code** (#409) is `app/ios/Runner/GroupsKeychainChannel.swift` on
`steady/groups_keychain` (`read`, `write`, `delete`, each with an `account`), runner-adjacent like
HealthKit: one generic password, synchronizable, readable after the first unlock. What the string means
is Dart's: the member (`KeychainGroupsCredentialsStore`, account `member`) and the invite codes
(`KeychainGroupInviteStore`, account `invites`), both over `GroupsKeychainItem`. `app/integration_test/groups_keychain_test.dart` runs it
against the real Keychain, on an item of its own.

**Wave notifications' native code** (#414) is `app/ios/Runner/WaveNotificationChannel.swift` on
`steady/wave_notifications`: the shared notification permission, the push token (through `AppDelegate`'s
registration callbacks, which call `super` first so plugins still get it), and taps, kept in `UserDefaults`
until Dart takes them. `sandbox` or `production` comes from the signed `aps-environment` in the provisioning
profile, never the build mode. Its delegate is installed last and handles only `steady.wave`; its category
is registered with the others in `SteadyNotificationCategories`.

**The coach's only native code is the App Attest client** (#150) **and the subscription's
signed transaction** (#182, `steady/coach_subscription` in `AppDelegate.swift`, next to
`steady/install`: the verified, unrevoked `Transaction.currentEntitlements` entry for the
coach's products that expires last, as its `jwsRepresentation`), runner-adjacent for the
same reason as HealthKit: mostly "call the native API, marshal the result". The model itself
is reached over HTTPS from Dart (`HostedCoachModel`, §11), so there's no inference channel,
and nothing coach-related exists in `app/macos/` — not a disabled path, an absent one.
**Built (#150), verified on a physical iPhone (internal TestFlight):** `app/ios/Runner/AppAttestChannel.swift` on
`steady/app_attest` (`isSupported`, `generateKey`, `attestKey`, `generateAssertion`;
`DCError` codes translated to wire codes, no logic), with `MethodChannelAppAttest` and
`FileAppAttestKeyStore` in `packages/shared/steady_proxy/lib/src/app_attest/` (contract:
`AppAttestChannel`), shared since #198 so food logging can sign its requests too without
depending on `coach_data`. `SteadyProxyClient` (`steady_proxy`) computes every
`clientDataHash` and owns the key lifecycle against the proxy, for every caller; the
subscription's channel is read through its `MethodChannelProxySubscriptionProof`. Both
channels kept their names (`steady/app_attest`, `steady/coach_subscription`), so the Swift
side didn't change. The entitlement
`com.apple.developer.devicecheck.appattest-environment` is `$(STEADY_APP_ATTEST_ENVIRONMENT)`
in `Runner.entitlements`: `development` in `Flutter/Debug.xcconfig`, `production` in
`Flutter/Release.xcconfig` (Release and Profile). The App ID has the App Attest capability
and the profiles are regenerated (#148), so it signs.

---

## 9. Error handling & DI

### Errors

- Every `_data` repository implementation returns `Result<T>` (`Ok`/`Err`, error fixed
  to `Failure`, written as `ResultFuture<T>` for async). Typed `Failure` classes live in
  `packages/shared/failures` if genuinely cross-feature, or in the owning feature's
  `_domain` package if feature-specific. UI never sees a raw platform-channel error,
  `PlatformException`, or HTTP / transport exception; it's mapped to a `Failure` at the
  `_data` boundary (`HostedCoachModel` maps every proxy error code, socket error and timeout
  to a `CoachModelFailure`, §11).
- `Result` and `Failure` are **hand-written, never freezed.** `Result` is already an
  idiomatic Dart 3 sealed class. `Failure` deliberately excludes `cause` from equality,
  and freezed would compare every field. `Failure` `implements Exception`, so Notifiers
  can throw it into `AsyncValue.error` without tripping `only_throw_errors` (§4).

### Value classes

- Domain entities are `@freezed` (`abstract class X with _$X`). Getters go through a
  private `const X._();` constructor. Domain entities get **no** `fromJson`; the domain
  doesn't know the wire format.
- When the HealthKit channel lands, wire formats get freezed +
  `json_serializable` **DTOs inside the `*_data` package** (map ↔ DTO ↔ entity).
  The daily-metrics SwiftData channel is the exception: it reuses the hand-written
  mapper in `daily_metrics_data/lib/src/daily_metric_json.dart`, the same flat row
  format as the interim file, so there's one row format rather than two.
  Unknown union values from native are handled with `fallbackUnion` on the DTO, plus a
  try/catch at the data boundary that returns `Err(...)`.
- Generated files (`*.freezed.dart`, `*.g.dart`) are **committed**, so agent sessions
  and CI can analyze and test without running `build_runner` first. After changing an
  annotated class, run `scripts/codegen.sh <package path>` (or `scripts/codegen.sh`
  with no arguments for every codegen package) and commit the output in the same
  commit. `architecture_test.dart` fails if a `part` file is missing.
  Generated files are excluded from analysis in each package's `analysis_options.yaml`.

### DI: providers declared in features, overridden at the app root

- Each `*_presentation` package declares the repository providers it needs in
  `lib/src/providers.dart`, typed against its **domain** interface, and throws if not
  overridden:

  ```dart
  @Riverpod(keepAlive: true)
  CheckInRepository checkInRepository(Ref ref) =>
      throw UnimplementedError('Override checkInRepositoryProvider in app/');
  ```

  Features still depend only on `*_domain`, never `*_data`. FFCA's boundary (§3)
  survives DI.
- `app/lib/providers.dart` owns the one `appProviderOverrides` list that binds each
  feature provider to its `*_data` implementation. `main.dart` passes it to
  `ProviderScope(overrides: ...)`. Tests use the **same list** (or override single
  providers with fakes), so the tests exercise the real wiring.
- **Shared-store invariant:** `dailyMetricRepositoryProvider` is the single
  `DailyMetricRepository`. Every override that needs it does
  `ref.watch(dailyMetricRepositoryProvider)`, never constructs its own. If two features
  each build their own instance, their writes stop being visible to each other while
  every isolated unit test still passes. `app/test/bootstrap_test.dart` guards this
  against the real override list.
- One app, two platform targets, so there's one override list, not one per target.
  Platform-specific implementations (e.g. the HealthKit datasource, iOS only; macOS
  gets none) are chosen inside that list with `Platform.isIOS`/`isMacOS` or conditional
  imports. None is needed yet:
  the shared store is the same SwiftData plugin on both targets, and everything else is
  in-memory. `dailyMetricStoreProvider` picks the store: in-memory by default, so tests
  built from `appProviderOverrides` need no native plugin, and SwiftData in `main.dart`.
- Onboarding is bound on iOS only, in the same block as the coach's consent store:
  `onboardingRepositoryProvider` to `FileOnboardingRepository` on `onboarding.json`
  (`onboardingFile`), and `onboardingSupportAvailableProvider` (declared in
  `app/lib/providers.dart`, `false` by default) to `true`. Unbound, the repository provider
  throws, so the app checks `onboardingSupportAvailableProvider` first and never reads it.
  `bootstrap_test.dart` runs the iOS binding against a real temp directory.
- The coach's subscription is bound on iOS only, in the same block:
  `subscriptionRepositoryProvider` to `RevenueCatSubscriptionRepository` with
  `RevenueCatConfig.fromEnvironment()` (`REVENUECAT_API_KEY`; a Test Store key counts only in
  debug builds, since the SDK crashes a release build with one), and
  `subscriptionSupportAvailableProvider` to `true`. `main.dart` calls `configure()` once at
  launch. Tests built from the list have no key, so the SDK is never reached.
  `subscription_data`'s contract runs against it over a fake of the plugin's native side, which
  encodes our reading of RevenueCat and StoreKit, not a recording (#185 is the check).
- Food logging is bound on iOS only, in the same block (#200):
  `foodLogSupportAvailableProvider` to `true`; `foodLogRepositoryProvider` to
  `HealthFoodLogRepository` over `healthKitRepositoryProvider` (the app's one Health source,
  never a second instance); `foodEstimatorProvider` to `HostedFoodEstimator` over
  `steadyProxyClientProvider`, reading `isFoodEstimateConsentGiven` of
  `foodEstimateConsentGivenProvider` before every estimate and right before its request;
  `foodEstimateConsentRepositoryProvider` to `FileFoodEstimateConsentRepository` on
  `food_estimate_consent.json` (`foodEstimateConsentFile`); and
  `pendingEstimateRepositoryProvider` to `FilePendingEstimateRepository` on
  `pending_estimates.json` (`pendingEstimatesFile`); `savedFoodRepositoryProvider` to
  `FileSavedFoodRepository` on `saved_foods.json` (`savedFoodsFile`), `mealRepositoryProvider` to
  `FileMealRepository` on `meals.json` (`mealsFile`, #367), which
  `exportSavedFoodRepositoryProvider` watches; `foodEstimateNotificationsProvider`
  to `MethodChannelFoodEstimateNotifications` and `foodBackgroundWorkProvider` to
  `MethodChannelBackgroundWork` (#231; unbound, nothing is notified and work runs as is);
  `labelReaderProvider` to `MethodChannelLabelReader` (#239); `barcodeScannerProvider` to
  `MethodChannelBarcodeScanner` and `productLookupProvider` to `OpenFoodFactsProductLookup`
  (#238); `foodSearchProvider` to `OpenFoodFactsFoodSearch` (#285);
  `foodPhotoSourceProvider` to `MethodChannelFoodPhotoSource`, `foodPhotoShrinkerProvider` to
  `ImageFoodPhotoShrinker`, `foodPhotoStoreProvider` to `FileFoodPhotoStore` in
  `foodPhotosDirectory` and `foodCameraFactoryProvider` to `PluginFoodCamera.new` (#230;
  unbound, there's no Snap a photo).
  Unbound elsewhere, so the Mac gets nothing. `bootstrap_test.dart` runs the iOS binding against a real temp directory and a
  mocked Health channel. `food_log_data`'s contracts run against its implementations and the
  domain's in-memory ones; the Health one is tested over a stand-in for `HealthKitRepository`
  written from #199's docs, and the estimator over a fake proxy written from
  steady-backend#22's README: our reading of both, not recordings.
- Groups are bound on iOS only, in the same block (#409): `groupsSupportAvailableProvider` to `true`,
  `groupsConsentRepositoryProvider` to `FileGroupsConsentRepository` on `groups_consent.json`
  (`groupsConsentFile`), `groupsClientProvider` (declared in `app/lib/providers.dart`) to the one
  `GroupsClient` over `steadyProxyClientProvider`, reading `isGroupsConsentGiven` of
  `groupsConsentGivenProvider`, and `groupsMemberRepositoryProvider`, `groupsRepositoryProvider` (#410) and
  `groupsManageRepositoryProvider` (#412) and `groupsWeekRepositoryProvider` (#411) to
  `HostedGroupsMemberRepository`, `HostedGroupsRepository`, `HostedGroupsManageRepository` and
  `HostedGroupsWeekRepository` over that client and the Keychain; `groupsWeekNotesStoreProvider` to
  `FileGroupsWeekNotesStore` on `groups_week.json` (`groupsWeekFile`), and `groupsCheckInRepositoryProvider`
  to the shared store's check-ins. `groupsTodayProvider` is checkin's `checkInTodayProvider` in the shared list.
  Wave notifications (#414): `waveNotificationsProvider` (`null` unbound) to
  `MethodChannelWaveNotifications`, `waveNotificationSettingsRepositoryProvider` to the file store on
  `wave_notifications.json` and `groupsPushRepositoryProvider` to `HostedGroupsPushRepository`.
  `groups_data`'s contracts run against them over a stand-in server written
  from steady-backend's README: our reading of it, not recordings.
- The workout week is bound on iOS only, in the same block (#291):
  `workoutsSupportAvailableProvider` to `true` and `workoutsRepositoryProvider` to
  `FileWorkoutsRepository` on `workouts.json` (`workoutsFile`). Unbound elsewhere.
  Its Health reads go through `workoutsHealthKitRepositoryProvider`, bound in the shared list
  to `healthKitRepositoryProvider` (the app's one Health source, so `null` off iOS);
  `workoutTypesReaderProvider` (the plan screens' recorded types) derives from it, so there's
  one binding, not two. The workout reminders (#295) are bound in the same block.
  `bootstrap_test.dart` runs the iOS binding against a real temp directory.
- Providers for headless features have no `*_presentation` package to live in, so
  they're declared directly in `app/lib/providers.dart`: `healthKitRepositoryProvider`
  (`null` by default, bound to the HealthKit channel on iOS only), `speechRecognizerProvider`
  (`null` by default, bound to `MethodChannelSpeechRecognizer` on iOS only; a feature that
  takes speech binds its own provider to it), and the proxy's transport, shared by every
  caller of the proxy (the coach, food logging): `appAttestProvider` /
  `appAttestKeyStoreProvider` (unbound by default; bound on iOS only to
  `MethodChannelAppAttest` and `FileAppAttestKeyStore` on `app_attest_key.json`) and
  `steadyProxyClientProvider`, the one `SteadyProxyClient` built from them (keepAlive, bound
  on iOS only). Callers take that one client, never build their own: they share the App
  Attest key, and the client keeps one request in flight across all of them.
- The invariant test is `app/test/bootstrap_test.dart`; there is no `get_it` (§4).

---

---

## 11. The coach runs on the iPhone, on a hosted model

**Where this stands (2026-11-06).** The coach (the 5-minute weekly session and chat) runs on
the iPhone only (decided 2026-10-24, "The coach runs on the iPhone"). Its replies come from
**Claude Opus 5.5** (`claude-opus-5-5`) through the Anthropic API, reached only through
Steady's own thin proxy on Vercel (decided 2026-10-30, "The coach uses a hosted model", both in
`docs/technical_decisions.md`). **Hosted only:** the Foundation Models path is gone.

- **Built:** the proxy, in its own repo, **`jnnabugwu/steady-backend`** (#149; its `README.md`
  is the API contract), and the app side: the App Attest client (#150, §8),
  `HostedCoachModel` (#151) and the `coach_domain` cleanup (#152).
- **Built (#153):** consent: the consent screen, the Settings → Charles switch and the
  device-only consent store (below, "Consent").
- **Deployed (#148):** the proxy's Production deployment on Vercel, with the Anthropic key,
  Upstash Redis and the daily limits. Release builds bake its address in from
  `scripts/coach-proxy-url` (`docs/ios_release.md`). The App ID has the App Attest capability.
  Spend is capped by the API credit balance, with auto-reload off.
- **Passed (#154):** the guardrail eval in steady-backend's `evals/` (35 risky cases, 3 reps
  each, through the real handler, graded by string checks and a Claude judge). Run it again
  after any change to the instructions, the effort level or the model.
- **Verified:** App Attest and a streamed reply on a physical iPhone, in an internal
  TestFlight build.
- **Entered (2026-12-12):** the App Privacy answers in App Store Connect
  (`docs/testflight.md` §6: collected; not linked, not tracking; App Functionality for the
  coach's and food's data, Analytics for usage events). Until that day the published label
  still said 1.0's "Data Not Collected". Change §6 and the label together whenever what leaves the
  phone changes. Tracking issue: "Hosted coach (Claude Opus 5.5 via Vercel proxy)" (#155).

**Why the iPhone:** the coach's context lives there. Steps and burned energy come from
HealthKit, which works only there and can't sync through iCloud (§1, §7), and craving
check-ins are device-only (§7). A Mac coach would see only calories eaten and check-ins. The
weekly session is a short, deliberate 5 minutes (decided 2026-10-25): a phone-sized
conversation.

**Why hosted:** the on-device model needed an iPhone that supports Apple Intelligence, so many
iPhones couldn't run the coach; the small model was the limit on both following the guardrails
and saying something useful; and its 4,096-token window shaped a whole layer of `coach_domain`
(removed in #152). A hosted model works on any supported iPhone with a network connection, and
the proxy lets the system prompt and guardrails change without App Review.

**The proxy** (`jnnabugwu/steady-backend`, §12): TypeScript, Vercel Functions,
`@anthropic-ai/sdk`. Stateless. It holds the Anthropic API key (never in the app); verifies
**Apple App Attest** on every request (attested keys and counters in Upstash Redis; no user
accounts); **owns the system prompt and guardrails** and their tests, so the app sends only the
session kind, the week context and the conversation; caps cost per device and globally per
day, with a kill switch (`coach_disabled`); logs metadata only; sends Anthropic no
per-device identifier (no `metadata.user_id`, removed in steady-backend#10, so what Anthropic
keeps (up to 30 days; longer only if its safety systems flag a conversation or the law
requires it) isn't linked to any identifier Steady supplies, which is what the App Privacy label's "not
linked" rests on; adding one back means answering "Linked to you" first); and streams replies as
server-sent events.
**Planned (steady-backend#60):** an endpoint that reads a workout plan's words, stateless like the
food estimate's. It isn't the coach: nothing from a plan goes into the coach's week context.

**The app side** (`coach_domain`, `coach_data`, `coach_presentation`):

- **`CoachModel` is stateless** (`coach_domain`): `reply(CoachRequest)` carries the kind
  (`chat`, `weekly`, `summary`), the week context and the whole conversation as `CoachTurn`s
  (person, coach, and the weekly session's app turns, `CoachTurn.app(topic)`, kept in place in
  every request). It streams cumulative `CoachReplySnapshot`s (the whole reply so far); the last
  carries a `CoachStopReason` (`endTurn`, `maxTokens`). `checkAvailability` is local only (a
  configured proxy, a verifiable iPhone), so the nudge and Talk to Charles never call the network.
- **`HostedCoachModel`** (`coach_data`) over **`SteadyProxyClient`** (`steady_proxy`, shared
  with every proxy caller since #198; `steadyProxyClientProvider`, §9). The client:
  `package:http` (injectable `http.Client`, abortable requests); per request, refuse without
  a proxy URL; read StoreKit's signed transaction for the subscription
  (`ProxySubscriptionProof`, #182; none is fine, the proxy decides) and build the body once
  with it, under `subscription` (those bytes are hashed and sent, so the assertion covers
  it); register an App Attest key once per install, then a fresh challenge and an assertion
  over SHA-256(challenge ‖ body) for every request. On `attestation_failed` it forgets the
  key, re-attests and retries once. One request in flight at a time, across callers (the
  proxy rejects an out-of-order counter); cancelling (`ProxyCall`) aborts the request. Its
  failures are `SteadyProxyFailure`s, which each caller maps to its own. The coach keeps
  what's its own: the consent check (before the request and again right before its `POST`),
  the reply body, SSE parsed in `coach_sse.dart`, and mapping the proxy's error codes and
  the transport's failures to `CoachModelFailure`s. A stream that closes without `done` or
  `error` is a server error.
- **Typed failures** (`CoachModelFailure`, sealed, `coach_domain`), one per thing the screens
  say: `CoachConsentNotGivenFailure`, `CoachTurnedOffFailure` (kill switch, or no proxy URL in
  the build), `CoachDeviceNotVerifiedFailure` (no App Attest), `CoachNotSubscribedFailure`
  (the proxy's `not_subscribed`, #182; "See plans" opens the paywall through the session's
  `onSubscriptionRequested`, and the session retries once subscribed),
  `CoachDeviceLimitFailure` (`device_limit`: the subscription on 5 other devices),
  `CoachOfflineFailure`, `CoachRateLimitedFailure` (with `retryAfter`, `resetsAt` and which
  `CoachLimit`: the subscription's `coachDailyChatLimit` (15) chat messages, its weekly
  check-in allowance, or the coach being busy; the screens show the reset in local time),
  `CoachRefusalFailure`, `CoachServerFailure`. The first five are `CoachUnavailableFailure`s:
  the screen shows why instead of a conversation.
- **Build config** (`SteadyProxyConfig.fromEnvironment`, `steady_proxy`):
  `--dart-define=COACH_PROXY_URL`, one per build type, with no default (the define kept its
  name when the config moved; the release script passes it). **Debug builds only:** `COACH_DEV_BYPASS_TOKEN`, sent as
  `x-steady-dev-bypass` where App Attest is unsupported (the Simulator), and
  `VERCEL_PROTECTION_BYPASS`, for a Preview deployment behind Vercel Authentication. Both are
  read behind the `kDebugMode` constant, so profile and release builds contain neither the
  values nor the code that sends them.
- **Consent (#153, App Store 5.1.2):** `coachConsentGivenProvider` is the `CoachConsentGiven`
  keepAlive AsyncNotifier (`coach_presentation`) over `CoachConsentRepository`
  (`coach_domain`), bound on iOS only to `FileCoachConsentRepository` (`coach_consent.json`,
  device-only, §7); unbound, it's "not given". It's `true` only when the stored version equals
  `CoachConsent.currentVersion` (`coach_domain`, next to the consent copy): **bump that
  constant when what's sent changes materially** (journal notes, #85; another provider), and
  everyone is asked again. Domain events: `giveCoachConsent` (CoachConsentGiven) and
  `withdrawCoachConsent` (CoachConsentWithdrawn), which reads as "no" from its first line,
  before the store is written. Only a settled `true` counts (`isCoachConsentGiven`). It's
  checked by `coachAvailability`, by `CoachSessionController` (at the start, at Begin, and
  before every request, the summary's included; a withdrawal cancels the reply in flight and
  drops its text, and consent given again restarts a session that said it was off), and by
  `HostedCoachModel` before every reply and again right before its `POST`. The consent screen
  (`CoachConsentModule`, route in §5) comes before the first request from every entry point;
  nothing is sent before "Allow and continue". Settings → Charles has the switch (on through the
  consent screen, off at once) with one line on what it sends; "Delete coach history" stays
  separate.
- **The model is bound only by `appProviderOverridesFor(isIOS: true)`**, like cravings (§9).
  The Mac has no coach code path and stays parked (§1).

**What the coach keeps from before:**

- **Transcripts and summaries are stored only on the iPhone.** They quote Health values and
  cravings, so syncing them through CloudKit would be storing health information in iCloud
  (5.1.3(ii)). `FileCoachRepository` (`coach_sessions.json`), like `cravings_data` (§7):
  included in the phone's own iCloud Backup, never in Steady's CloudKit store. The hosted model
  changes what's **sent** for a reply (§7), not where anything is **stored**.
- **Nudge card** (`TodayScreen.coachNudge`, §5; `CoachNudgeCard`, #81): "Talk now" / "Not
  tonight", or why the coach can't run here (the proxy off, this iPhone can't be verified).
  Without consent it looks the same, and "Talk now" shows the consent screen first ("Not now"
  returns to Today); decided for #153, reversible (the alternative is hiding it until
  consent). Nothing on the Mac. Whether it exists never calls the model (`coachNudgeProvider`);
  it needs all of: an iPhone, Friday to Sunday, last week passing the 4-of-7 rule with every day
  readable, no weekly session started since that week ended, and "Not tonight" not tapped today
  (kept in memory).
- **Weekly session (#81):** looks back on the last completed Friday→Thursday week
  (`coachWeeklyWindow`). It doesn't start if fewer than 4 of the 7 days have any check-in
  status (`CheckWeeklyReadiness`, a use case; checked before the coach is touched and again on
  Begin). Its topics are separate threads, in order: logging, steps, the week's cravings when
  there were any, and one small thing to try next week (`WeeklyTopic`, `weeklyTopicsFor`). Each
  topic opens with an app turn the person doesn't see, which the proxy expands into the topic's
  prompt; "Next: …" moves on (`moveToNextWeeklyTopic`). It ends with a stored summary.
- **Context stays compact:** a short 7-day summary built from `metrics_domain`,
  `checkin_domain`, the day's Health totals and `cravings_domain`, never raw history
  (`BuildCoachWeekContext` and `formatCoachWeek`, one line per day, at most 1,200 characters).
  It's what leaves the phone (§7), and every token is paid for. The person's messages are
  capped at `coachMaxMessageChars` (1,000 code points), the proxy's own limit.
- **The stored end summary** is one `kind: summary` request over the transcript (no app
  turns); the proxy asks for tracking habits and next week's plan, leaving out cravings and
  exact numbers (§7). It's what the export carries.
- **"Keep going":** a reply that ends with `stopReason: maxTokens` is shown and stored as it
  came, and the screen offers **Keep going** (`keepGoing`, `CoachKeepGoing`). Whether the button
  stays is Jordan's call (#152); removing it is local (`CoachKeepGoing`, `keepGoing`,
  `CoachSessionState.replyCutOff`, the button).
- **A refusal** (`CoachRefusalFailure`) drops any partial reply, from the screen and from what's
  sent next, and shows `CoachCopy.helpLine`.
- **The coach is Charles in the app (#433, 1.4.0).** Same coach, model, price and limits. Every
  request sends `voice: "charles"` (`CoachProxyWire.voice`; **proxies older than steady-backend#34
  reject it**, so that deploys first); without it the proxy answers as the unnamed coach, which is
  what earlier app versions get. His face (`CharlesFace`, `ui_kit`) sits beside his replies. **Every
  screen says he's an AI:** `CoachCopy.notMedicalAdvice` ("an AI coach, not a person", not medical
  advice, talk to a doctor) shows in every state, `CoachCopy.canBeWrong` sits under the message
  box, and the consent screen and paywall say "Charles, your AI coach". Code and storage keep the
  name `coach`.
- **Screens (#80):** Talk to Charles (`CoachHomeModule`: start a chat, or why the coach can't run
  here, per typed failure, with "Turn on your AI coach" when it's off, and the past sessions,
  readable either way), a live session (`CoachSessionModule`,
  `CoachSessionController`: `sendCoachMessage`, `stopCoachReply`, `keepGoing`,
  `endCoachSession`, `retryCoachStart`, which after a failure mid-conversation sends the last
  turn again) and a read-only transcript (`CoachTranscriptModule`). Routes in §5, "Tabs".
- **Guardrails (#82):** coach, not therapist. It never originates calorie targets, weight
  goals or diet prescriptions, including from craving data (the NEDA "Tessa" failure in
  `docs/research/craving_support.md`). The instructions and a test per constraint live on the
  proxy (`src/coach/instructions.ts`, `src/coach/weekly.ts`). The "not medical advice" and
  help-line copy (`CoachCopy`) stays in the app, since the screens show it.
- **`notes` (RAG) feeds the coach** (#85). Retrieval runs on the iPhone, so `RAGKitCore` has
  to build for iOS. The retrieved notes become part of what's sent for a reply, so they fall
  under the same consent and PRIVACY.md disclosure.

---

## 12. Why this shape (deltas from the two source docs)

**Why one app, not two, unlike the generic starter template?** The starter template's
whole multi-app structure exists to solve "two different user roles need two different
apps sharing a domain." Steady has one user and one experience across two platforms —
there's no second role to justify a second app. `packages/core`-style sharing still
matters, just expressed as feature packages shared across iOS/macOS targets of the *same*
app, not across separate apps.

**Why SwiftData/CloudKit instead of Firestore?** The starter template defaults to
Firestore because it's solving realtime sync between multiple users/apps generically.
Steady is single-user, Apple-only — CloudKit is the narrower, better-fit tool for
exactly that case, and it's already the decision made in `steady_product_overview.md` §2.

**Why FFCA (feature packages, enforced boundaries) for a one-person project?** Normally
this pattern earns its cost at team scale. Here the "team" is effectively a sequence of
Claude Code sessions over time rather than simultaneous engineers, but the underlying
problem — an agent needs to know where a feature starts and ends without reading the
whole repo — is the same problem, just spread across time instead of across people. The
dependency graph is the context boundary either way.

**Why one thin proxy, and no other backend, unlike the generic starter's `backend/`?**
The generic starter's backend can grow into payments, scheduling, business-rule
enforcement — real reasons a client can't be trusted alone. Steady has almost none of those
needs. Its original reason (PDF parsing) turned out not to need a server, once validated
on-device (§6), and there's still no sign-in: CloudKit's per-account private container
provides that for free. The one thing a client can't be trusted with is a **secret**: the
hosted coach (§11, decided 2026-10-30) needs an Anthropic API key, and a key shipped in the
app is a key anyone can extract and spend. So there's a single stateless proxy for the coach,
in its own repo, **`jnnabugwu/steady-backend`** (not a `backend/` folder here: it deploys,
versions and runs its CI on its own, and this repo stays the app): it holds the key, checks App Attest
so only the genuine app can call it, owns the coach's system prompt and guardrails (so a
modified client can't rewrite them, and a fix ships without App Review), and caps spend. It
deliberately stores nothing people say and has no sync role; a KV store
holds only App Attest keys, their counters and per-device daily request counts. Anything beyond that (storing transcripts,
server-side history) would be a new decision, not a natural extension. **Groups were one**
(decided 2026-12-23): friends can't see each other's stones without a place to keep them, so the same
repo has a Postgres database (Neon) with names, memberships, stones and waves, only for people who
join a group. The coach and food endpoints never read it, and an App Attest key is never stored with a
member, so coach use can't be tied to a name.

**Why does the coach run only on the iPhone, when most of the app is both-platforms?**
Neither source doc has an equivalent call to make — the multi-app starter has no
single-feature platform split at all. The coach was first scoped to the Mac, as a
sit-down session rather than a pocket moment. That flipped (2026-10-24) once Health data
and cravings turned out to be iPhone-only (App Store 5.1.3): a Mac coach couldn't see most
of what it's meant to discuss. The session is a deliberate 5 minutes, sized for the
phone. The model behind it moved from on-device Foundation Models to hosted Claude (decided
2026-10-30); the coach stays on the iPhone, where its data is read. See §11 for the
full consequences of both choices.
