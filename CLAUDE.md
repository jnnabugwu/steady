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
  `ThemeData`), and every feature screen. Feature and app `lib/` code uses
  `shadcn_flutter` / `ui_kit` widgets only, never Material: no
  `package:flutter/material.dart` import. See §5, "App shell".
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

```text
steady/
├── app/                          # The Flutter app — iOS + macOS targets, one codebase
│   ├── lib/
│   │   ├── app_router.dart        # routerProvider + typed routes, wires feature callbacks (§5)
│   │   ├── app_shell.dart          # AppShell: the tab branches over the flat SteadyTabBar (§5);
│   │   │                            # tab_swipe.dart: swiping between them
│   │   ├── providers.dart          # appProviderOverrides: binds feature providers to impls (§9)
│   │   ├── onboarding.dart         # once-per-launch onboarding decision; screen 2's
│   │   │                            # answer (or About me's) for Today's cards (§5)
│   │   ├── onboarding_promise.dart # screens 9 and 10: the promise, the evening reminder (§5)
│   │   ├── health_access.dart      # Apple Health: refresh (never asks) and request (§1)
│   │   ├── usage_sharing.dart      # PostHog (App Store + TestFlight): install check, opt-out (§1)
│   │   ├── appearance.dart         # light by day, dark from 6 PM, and the choice (§5)
│   │   ├── screen_tracking.dart    # screen views + time on screen for usage events (§1)
│   │   ├── story_share.dart        # the Story share card (1080×1920) from Today's week card
│   │   ├── today_screen.dart       # TodayScreen, served at `/` by HomeRoute: composes the
│   │   │                            # features' Today cards (§5)
│   │   └── main.dart               # ProviderScope + ShadcnApp.router
│   ├── test/                      # bootstrap_test (shared-store invariant), app_router_test,
│   │                                # today_screen_test, onboarding_test
│   ├── ios/
│   └── macos/
│
├── features/                      # One folder per feature; FFCA layer packages inside
│   ├── announcements/              # Something new, said once on Today in the tortoise's box.
│   │   │                            # Shipped with the release, never fetched
│   │   ├── announcements_domain/    # Announcement, nextAnnouncement, AnnouncementRepository
│   │   ├── announcements_data/      # announcements.json: which were seen (device-only)
│   │   └── announcements_presentation/ # AnnouncementBox, CurrentAnnouncement. The list,
│   │                                # who each is for and its button: app/lib/announcements.dart
│   ├── account/                    # iCloud account status + non-blocking sync banner. No login:
│   │   │                            # the Apple Account is the account (§1, §7)
│   │   ├── account_domain/          # AccountStatus, AccountStatusRepository
│   │   ├── account_data/            # `steady/account` channel datasource (Swift side in
│   │   │                            # app/macos MainFlutterWindow, app/ios AppDelegate)
│   │   └── account_presentation/    # AccountStatusController, ICloudSyncBanner
│   ├── metrics/                    # Weekly view + metrics history (reads the shared DailyMetric)
│   │   ├── metrics_domain/          # Dart: entities, repository interfaces
│   │   ├── metrics_data/            # Dart: SwiftData-channel datasource, repo impl
│   │   └── metrics_presentation/    # Flutter: weekly view, history page, a metric's week/
│   │                                # month detail (MetricDetailModule), Notifiers, Module
│   ├── checkin/                    # End-of-day logged/partial/skipped status
│   │   ├── checkin_domain/
│   │   ├── checkin_data/
│   │   └── checkin_presentation/
│   ├── cravings/                   # iPhone only: the guided craving flow. Device-only
│   │   │                            # storage, never synced (see §7)
│   │   ├── cravings_domain/         # CravingEvent, CravingRepository, weekly summary
│   │   ├── cravings_data/           # FileCravingRepository: JSON file in app support
│   │   └── cravings_presentation/   # Flow module, home section, Settings card
│   ├── coach/                      # iPhone only: weekly session + chat. The Mac has no
│   │   │                            # coach code path (§11)
│   │   ├── coach_domain/
│   │   ├── coach_data/              # HostedCoachModel (SSE replies from the proxy in
│   │   │                            # jnnabugwu/steady-backend over steady_proxy, §11),
│   │   │                            # plus the device-only transcript store, like cravings (§7)
│   │   └── coach_presentation/       # session + chat screens and the nudge card; reads
│   │                                 # other features' domains for its context
│   ├── dance_video/                # iPhone only: Film with Charles (#332; the app may call the
│   │   │                            # tortoise Charles here). Film with him on the preview, or
│   │   │                            # choose a video (system picker); DanceVideoComposer.swift
│   │   │                            # lays the dance's frames over it on the phone; share or
│   │   │                            # Save to Photos (add-only). Temp files, never sent. All on
│   │   │                            # steady/dance_video. Entry: "Dance with Charles", in Share your week only
│   │   ├── dance_video_domain/      # DanceRecording, DancePlacement; permissions, picker,
│   │   │                            # composer and saver interfaces
│   │   ├── dance_video_data/        # their method-channel implementations
│   │   └── dance_video_presentation/ # DanceCameraFlow, DanceCameraModule, PluginDanceCamera
│   │                                # (the `camera` plugin, with sound). app/pubspec.yaml pins
│   │                                # camera_avfoundation 0.11.0+1: later ones turn the front
│   │                                # camera sideways on iPhone 17 Pro (flutter#196204)
│   ├── food_log/                   # iPhone only: food logging (#205). The log is Apple
│   │   │                            # Health; estimates come from the proxy (§11)
│   │   ├── food_log_domain/         # FoodEstimateRequest, FoodEstimator, FoodEstimate,
│   │   │                            # FoodEstimateFailure; FoodLogRepository, FoodEntry;
│   │   │                            # PendingEstimate + its repository; FoodEstimateConsent
│   │   │                            # (copy, version) + its repository; SavedFood +
│   │   │                            # SavedFoodRepository, RecentFood, FoodPortion (#237); Meal +
│   │   │                            # MealRepository (My meals, #367);
│   │   │                            # NutritionLabel, LabelReader, FoodCameraFailure (#239);
│   │   │                            # FoodEstimateNotifications, FoodBackgroundWork (#231);
│   │   │                            # FoodPhotoSource, FoodPhotoShrinker, FoodPhotoStore,
│   │   │                            # the photo's size (#230); FoodProduct, FoodAmount,
│   │   │                            # productFood, BarcodeScanner, ProductLookup (#238);
│   │   │                            # FoodSearch, FoodSearchHit, foodSearchQuery,
│   │   │                            # foodNameMatches (#285); lib/testing.dart fakes
│   │   ├── food_log_data/           # HostedFoodEstimator (POST /api/food/estimate over
│   │   │                            # steady_proxy, response DTO), HealthFoodLogRepository
│   │   │                            # (health_sync's food writes), pending_estimates.json
│   │   │                            # food_estimate_consent.json and saved_foods.json
│   │   │                            # (FileSavedFoodRepository), meals.json
│   │   │                            # (FileMealRepository) (device-only, §7);
│   │   │                            # MethodChannelLabelReader + parseNutritionLabel (#239,
│   │   │                            # steady/label_reader); the steady/food_estimates
│   │   │                            # channel (#231, §8); the photo's shrink (`image`, on an
│   │   │                            # isolate), its file in caches and the steady/food_photo
│   │   │                            # channel (#230, §7, §8); MethodChannelBarcodeScanner
│   │   │                            # (steady/barcode) + OpenFoodFactsProductLookup and
│   │   │                            # its DTO (#238); OpenFoodFactsFoodSearch
│   │   │                            # (Search-a-licious) and its DTO (#285);
│   │   │                            # lib/testing/ contracts
│   │   └── food_log_presentation/   # Providers; Log food (#202: FoodLogModule, the
│   │                                # FoodLogFlow Notifier), the + sheet (#229:
│   │                                # AddSheet, showAddSheet), Today's FoodTodayCard,
│   │                                # FoodEntryModule; the consent (#203:
│   │                                # FoodEstimateConsentModule, its Notifier,
│   │                                # FoodEstimatesSettingsCard) and the limit copy;
│   │                                # saved and recent foods (#237: SavedFoodsSection in
│   │                                # the + sheet, QuickLogController, the undo banner,
│   │                                # SavedFoodsModule, SavedFoodsSettingsCard);
│   │                                # Read a label's steps (#239: label_steps.dart);
│   │                                # Scan a barcode's (#238: product_steps.dart);
│   │                                # Search foods (#285: food_search_step.dart);
│   │                                # background estimates (#231: PendingMeals, the
│   │                                # ready banner, the notification prompt); Snap a
│   │                                # photo (#230: FoodPhotoModule, FoodPhotoFlow,
│   │                                # FoodCamera over the `camera` plugin)
│   ├── groups/                     # iPhone only: Groups (#416), a few friends who see each other's
│   │   │                            # stones: the foundation (#409), start, join and invite (#410),
│   │   │                            # its tab (#431), managing, leaving and reporting (#412), and the week and
│   │   │                            # waves (#411)
│   │   ├── groups_domain/           # GroupsMemberRepository, GroupsRepository,
│   │   │                            # GroupsManageRepository, GroupsWeekRepository, FriendGroup, MyGroups,
│   │   │                            # GroupInvite, GroupStone, GroupWave, GroupsWeekNotes + its store,
│   │   │                            # GroupsConsent (copy, version) + its repository, GroupsFailure;
│   │   │                            # lib/testing.dart fakes
│   │   ├── groups_data/             # GroupsClient, HostedGroupsMemberRepository,
│   │   │                            # HostedGroupsRepository, HostedGroupsManageRepository,
│   │   │                            # HostedGroupsWeekRepository, groups_week.json (device-only, §7), the
│   │   │                            # member's secret and the invite
│   │   │                            # codes in the Keychain (steady/groups_keychain, §8),
│   │   │                            # groups_consent.json (device-only, §7); lib/testing/ contracts
│   │   └── groups_presentation/     # providers, GroupsConsentGiven, GroupsConsentModule;
│   │                                # GroupsHomeModule, StartGroupModule, JoinGroupModule,
│   │                                # GroupView, GroupWeekView, GroupShelves,
│   │                                # PersonCairn, GroupInviteModule, ManageGroupModule,
│   │                                # GroupRulesModule, GroupsNoticesView, GroupsSettingsCard and their
│   │                                # controllers; GroupsWeekSync
│   ├── pdf_import/                 # Upload flow; parses on-device via pdfrx_engine,
│   │                                # writes DailyMetric rows straight to SwiftData
│   │   ├── pdf_import_domain/
│   │   ├── pdf_import_data/         # CalAIParser lives here — see §6
│   │   └── pdf_import_presentation/
│   ├── onboarding/                 # iPhone only: the ten-screen first-launch flow and
│   │   │                            # About me. Device-only storage, never synced (§7)
│   │   ├── onboarding_domain/       # OnboardingRecord, AboutMe, OnboardingStep,
│   │   │                            # OnboardingRepository; lib/testing/ in-memory fake
│   │   ├── onboarding_data/         # FileOnboardingRepository: onboarding.json in app support
│   │   └── onboarding_presentation/ # OnboardingModule (callbacks only), its controller;
│   │                                # screen 1's stone lands on the mascot's back
│   │                                # (FirstStone), screen 10 sets it beside the cairn;
│   │                                # Settings → About me (AboutMeModule, its controller,
│   │                                # the AboutMeSettingsCard row)
│   ├── reminder/                   # iPhone only: the check-in reminder (#211), an opt-in
│   │   │                            # evening notification answered on the lock screen
│   │   ├── reminder_domain/         # ReminderSettings, ReminderAnswer, reminderTimes,
│   │   │                            # ReminderScheduler; lib/testing.dart fakes
│   │   ├── reminder_data/           # steady/checkin_reminder channel, reminder.json
│   │   └── reminder_presentation/   # ReminderSync (saves answers, schedules the week),
│   │                                # CheckInReminderSettingsCard and its controller
│   ├── workouts/                   # iPhone only, free (#297): the workout week. A plan (up to
│   │   │                            # 5 items, times a week), links to Apple Health workouts
│   │   │                            # and "yes" answers, device-only (§7)
│   │   ├── workouts_domain/         # WorkoutPlan, WorkoutLinks, WorkoutAnswer, workoutWeek
│   │   ├── workouts_data/           # FileWorkoutsRepository: workouts.json in app support
│   │   └── workouts_presentation/   # the controller, the plan / "What counts" / setup
│   │                                # screens, Today's card, the Week view, Settings' card
│   ├── workout_reminder/           # iPhone only: the opt-in morning and evening workout
│   │   │                            # reminders (#295), apart from the check-in reminder
│   │   ├── workout_reminder_domain/  # settings, workoutReminderNotices (which days get which
│   │   │                            # notification), the scheduler and settings interfaces
│   │   ├── workout_reminder_data/    # steady/workout_reminder channel, workout_reminders.json
│   │   └── workout_reminder_presentation/ # WorkoutReminderSync, the switches' controller
│   ├── subscription/               # iPhone only: the coach's subscription (#179). Nothing
│   │   │                            # stored by Steady: the store is the record
│   │   ├── subscription_domain/     # SubscriptionStatus, SubscriptionOffer,
│   │   │                            # SubscriptionRepository, failures; lib/testing/ fake
│   │   ├── subscription_data/       # RevenueCatSubscriptionRepository: the only package
│   │   │                            # that imports purchases_flutter; lib/testing/ contract
│   │   └── subscription_presentation/ # PaywallModule (Steady's own, shadcn), the status
│   │                                # controller, CoachSubscriptionCard, the Settings card
│   ├── speech/                     # iPhone only, headless: on-device speech-to-text for
│   │   │                            # describing a meal (#201). The audio is never stored
│   │   │                            # or sent. A feature, not packages/shared: it owns a
│   │   │                            # native channel, is bound on iOS only and changes on
│   │   │                            # its own (SpeechAnalyzer later), like health_sync (§3)
│   │   ├── speech_domain/           # SpeechRecognizer, SpeechSession, SpeechEvent,
│   │   │                            # SpeechFailure, the 3 s / 60 s limits; lib/testing.dart fake
│   │   └── speech_data/             # steady/speech channel (app/ios/Runner/SpeechChannel.swift):
│   │                                # MethodChannelSpeechRecognizer runs the limits
│   ├── workouts/                   # iPhone only: the workout week (#291, tracking #297): a plan
│   │   │                            # of up to 5 items, links from Health's workout types and the
│   │   │                            # person's "yes" answers. Device-only storage, never synced (§7)
│   │   ├── workouts_domain/         # PlanItem, WorkoutPlan, WorkoutAnswer, WorkoutsData (the
│   │   │                            # rules), WorkoutsRepository, workoutWeek (pure);
│   │   │                            # lib/testing.dart in-memory fake
│   │   ├── workouts_data/           # FileWorkoutsRepository: workouts.json in app support;
│   │   │                            # lib/testing/ contract
│   │   └── workouts_presentation/   # providers, WorkoutsController, workoutWindowContaining,
│   │                                # the plan / "What counts" / setup / Log a workout screens,
│   │                                # the undo banner, Today's card, the Week view
│   └── notes/                      # Planned (RAG) — headless for now, see docs §8
│       ├── notes_domain/
│       └── notes_data/              # Talks to RAGKitCore via rag_kit plugin (see §8)
│
├── packages/
│   └── shared/
│       ├── ui_kit/                  # Design tokens from docs §10, brand-agnostic widgets,
│       │                            # the mascot (SteadyTortoise, #176; §5, "App shell") and
│       │                            # loading: SteadyLoading, SteadyProgressBar, SteadySkeleton
│       │                            # (docs/ux_practices.md, "Loading")
│       ├── failures/                # Shared typed Failure classes, Result, Unit
│       ├── analytics/               # AnalyticsEvent (every usage event,
│       │                            # §1) + analyticsProvider, lib/testing.dart
│       ├── daily_metrics_domain/    # Shared DailyMetric entity + DailyMetricRepository
│       ├── daily_metrics_data/      # SwiftDataDailyMetricRepository (the shared store, §7,
│       │                            # §9), in-memory + file impls, lib/testing/ contract
│       ├── golden_testing/          # Tests only: how goldens compare (macOS edge smoothing
│       │                            # allowed). scripts/test-goldens.sh runs them all
│       └── steady_proxy/            # The proxy's transport, for every caller (coach, food
│                                     # log): SteadyProxyClient, SteadyProxyConfig, App
│                                     # Attest (§8), the subscription proof; lib/testing.dart
│
├── packages_native/
│   ├── daily_metrics_store/         # Flutter plugin: SwiftData @Model behind the
│   │   └── darwin/                   # steady/daily_metrics channel, thin bridge (§7, §8)
│   ├── rag_kit/                     # Thin Flutter plugin — MethodChannel bridge only
│   │   ├── ios/Classes/
│   │   └── macos/Classes/
│   └── RAGKitCore/                  # Standalone Swift Package — embeddings, chunk store,
│                                     # cosine-similarity retrieval. Zero Flutter dependency,
│                                     # unit-testable via `swift test`. See docs §8.
│
└── docs/
    ├── steady_product_overview.md
    ├── technical_decisions.md        # Decision records (D1–D6 and others)
    ├── BUILD_CHECKLIST.md            # What's built vs. outstanding
    ├── ROADMAP.md                    # What each version changed, and what's planned
    ├── ios_release.md                # Building, signing and uploading an iOS release
    └── freezed_riverpod_migration.md # Migration plan + factory run record
```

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
only** (never another feature's `_data` or `_presentation` — that's the FFCA boundary,
enforced by the dependency graph, not a review comment). Shared packages under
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
mandate before any screen existed, so no Blocs were ever written; don't add `bloc` or
`flutter_bloc` to any package. The full decision record (D1–D6) is in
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

Typed routes are required here (see §1): a link into a specific day's check-in (from a
share card, or a future widget or shortcut) has to land on that day from a cold start —
`CheckInRoute(date: DateTime)`, not a bare `/checkin` string a screen then has to figure
out the date for separately — and typed routes make that date a compile-checked
parameter. `CheckInRoute` resolves `/checkin/<date>` from a cold start today, and
`app/test/app_router_test.dart` covers it. (The check-in reminder (#211) doesn't link
into a day: it's answered on the notification itself, and tapping the banner opens Today.)

Following FFCA's routing pattern, **features never import the router or each other's
routes.** A feature's `presentation` Module exposes typed callbacks; the app layer wires
those callbacks to real routes. The repository isn't a constructor argument. The Module
reads it from the feature's own provider, which the app root overrides (§9):

```dart
// features/checkin/checkin_presentation/lib/src/check_in_module.dart — the feature
// knows a check-in was completed. It does not know, or care, what happens next.
class CheckInModule extends ConsumerWidget {
  const CheckInModule({
    required this.date,
    required this.onCheckInCompleted,
    super.key,
  });

  final DateTime date;
  final void Function() onCheckInCompleted; // called only after a successful log

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Family key normalized to midnight (§4): one provider per calendar day.
    final day = DateTime(date.year, date.month, date.day);
    final checkIn = ref.watch(checkInControllerProvider(day));
    // ...
  }
}
```

```dart
// app/lib/app_router.dart — the app layer, where features are allowed to meet.
// Declared as `TypedGoRoute<CheckInRoute>(path: 'checkin/:date')`, nested under
// HomeRoute in AppShellRoute's Today branch, so its location is `/checkin/<date>`.
class CheckInRoute extends GoRouteData with $CheckInRoute {
  const CheckInRoute({required this.date});

  @CustomParameterCodec(encode: encodeCheckInDate, decode: decodeCheckInDate)
  final DateTime date;

  // The app chooses what completion means. Today: the screen stays up showing the
  // logged status, and the coach's weekly readiness is read again (a past day's
  // check-in can change it). Another route might pop, or go somewhere else.
  @override
  Widget build(BuildContext context, GoRouterState state) {
    final container = ProviderScope.containerOf(context, listen: false);
    return CheckInModule(
      date: date,
      onCheckInCompleted: () {
        if (container.read(coachSupportAvailableProvider)) {
          container.invalidate(weeklyReadinessProvider);
        }
      },
    );
  }
}
```

Facts about that route worth knowing before adding the next one:

- `go_router_builder` 4.x generates a public mixin, `$CheckInRoute` (not
  `_$CheckInRoute`), plus the `$appRoutes` list that `routerProvider` hands to
  `GoRouter`.
- **Constructors use the classic form, `const ClassName(...)`**, not `const new(...)`.
  The `unnecessary_type_name_in_constructor` lint, which suggests `new(...)`, is disabled
  in every package's `analysis_options.yaml`.
- **Date encoding.** `encodeCheckInDate` writes only the calendar date, `yyyy-MM-dd`
  (`/checkin/2026-10-19`), and drops any time component. `decodeCheckInDate` keeps only
  the path segment's leading `yyyy-MM-dd` (via `checkInCalendarDate`) and ignores any
  time or UTC offset after it, so `/checkin/2026-10-19T21:30:00` and
  `/checkin/2026-10-19T23:30:00-05:00` both resolve to local midnight on the 19th; an
  offset can't move the date across midnight. Impossible dates (`2026-02-30`) are
  rejected, and the decoder throws a `FormatException` for a segment without a valid
  leading date.
- **Malformed deep links go home.** `routerProvider`'s top-level `redirect`
  (`redirectMalformedCheckIn`) sends a `/checkin/<segment>` with no valid leading date
  (e.g. `/checkin/garbage`, `/checkin/2026-02-30`) to `/`, so `CheckInRoute` is never
  built for it.
- **`onCheckInCompleted` only refreshes the coach's weekly readiness** (iPhone): a
  past day's check-in can change whether last week passes the 4-of-7 rule behind
  Today's coach nudge. The screen itself stays up. `CheckInModule` normalizes `date`
  to midnight itself, for its provider key.
- When a callback does need a provider (e.g. `HomeRoute`'s import refresh), read the
  container once in `build` with `ProviderScope.containerOf(context, listen: false)`
  and close over it. An `Err` with no UI to show it in is reported via
  `FlutterError.reportError`, not dropped.

The `GoRouter` itself is `routerProvider`, a `@Riverpod(keepAlive: true)` provider in
`app/lib/app_router.dart`, so redirects can read providers later without a second DI
path. Its redirects are `redirectMalformedCheckIn` (above) and `redirectGroupInvite`, which
keeps an invite link's code out of the router ("Groups", below). Its `initialLocation`
is `/` (`HomeRoute`, the Today screen). That's only the fallback: on a cold start from a deep link the platform's initial route wins,
because `overridePlatformDefaultLocation` is left `false`.

Whatever opens the link (a share card, a widget, a shortcut) only has to produce
`/checkin/<date>`; the typed route resolves it without any feature needing to know about
deep linking at all.

**Tabs.** `AppShellRoute` is a typed `StatefulShellRoute` (`app/lib/app_router.dart`),
laid out by `AppShell` (`app/lib/app_shell.dart`) with the flat `SteadyTabBar` over
its content's bottom edge (#502). Four branches, each with its own navigation stack: Today
(`/`, `HomeRoute`), Week (`/week`, `WeekRoute`, the metrics history), Groups (`/groups`,
`GroupsRoute`, #431, below, "Groups") and Settings (`/settings`, `SettingsRoute`). **The coach has no tab (#433):** Talk to Charles (`/coach`, `CoachRoute`,
iPhone only) is nested under `HomeRoute`, on the root navigator over the shell. The + sheet
pushes it, so back returns to the tab the person was on, and a cold start has Today beneath
it. `CoachRoute.redirect` sends `/coach` and everything under it home on the Mac, so no coach
screen is ever built there. **On the iPhone the bar has three tabs (Today, Week, Groups) and a +
in it** (#229, #431): `visibleBranches(addSheet:, groups:)` drops Settings where
the + sheet exists (`foodLogSupportAvailableProvider`) and Groups where they aren't bound
(`groupsSupportAvailableProvider`, the Mac), and `SteadyTabBar.onAdd` draws the
teal + at its end. **A sideways swipe moves between the tabs** (`TabSwipe`), only from a tab's own page: on one
opened from it (a check-in), a swipe isn't about the tabs. A row that scrolls sideways keeps its own drag. A swipe
records no button tap, only the screen view. **Settings keeps its branch, with no tab**: the
gears in Today's, Week's and Groups' headers go to `/settings`, no tab is lit there
(`SteadyTabBar.selectedIndex` `null`), and About me and cold starts work as before. It stays
a branch rather than a top-level route so it keeps its own stack and the bar. The Mac, with
no +, keeps its Settings tab. The + opens the + sheet (`_openAddSheet`, food_log's `AddSheet` through `showAddSheet`, over the shell; it
scrolls when taller than the screen). **Its top is a small landscape (#493)** with this week's boulders
(`AddSheet.cairn`, which the app fills with checkin's `SmallWeekStack`), drawn by `ui_kit`'s `SteadySheet` and
`SteadySheetScene` and left out on a short screen or with large text (`SteadySheetScene.fits`). **Grouped in
1.3.2 (#310):** three tiles under "Add food" (#432) in one row, stacked with large text. **Camera** opens a short list in place (Snap a photo (#230)
where `foodPhotosAvailableProvider` is `true`, Scan a barcode (#238), Read a label (#239));
**Describe** goes straight to Log food; **Search** opens a search row (it looks like a field and
opens Search foods (#285), where the typing happens) and Add by hand. One group is open at a time,
and a Camera tile with none of its three callbacks bound is left out. Closed, the sheet shows "Again": saved
and recent foods (#237, `AddSheet.savedFoods`, `SavedFoodsSection(compact: true)`: one row of
chips, the ½×/1×/1½×/2× amount as one pill that cycles, below); open, it hides them. **Four rows at the bottom (#432, #493)**,
each with its own small drawing (a dumbbell, a salad bowl and Charles): Log a workout, Create a meal, Talk to Charles (`onCoachRequested`, `AddSheetChoice.coach`,
`addCoach`; the badge while not subscribed; it opens `CoachRoute`, whose own cards ask for the subscription, then
consent) and "Having a craving?" (iPhone). One whose callback is `null` is left out (the Cal AI import left the
sheet, #370). Today's own "Having a craving?" section stays for this release too. Under `/coach`: `CoachChatRoute` (`/coach/chat`, a live
session, on the root navigator over the shell) and `CoachTranscriptRoute`
(`/coach/sessions/<id>`, a past session, read-only, also over the shell).
`CheckInRoute` (`/checkin/<date>`) and `CravingRoute` (`/craving`, iPhone only) are nested
under `HomeRoute`, so Today is beneath them even on a cold start; the check-in keeps the
tab bar, while `CravingRoute` is presented on the root navigator over the shell.
`ImportRoute` (`/import`) is top-level, on the root navigator over the shell.
`OnboardingRoute` (`/onboarding`, iPhone only) is top-level too, and is gone to rather
than pushed, so it replaces the shell (below, "First launch"). `AboutMeRoute`
(`/settings/about-me`, iPhone only) is nested under `SettingsRoute`, inside the tab
(below, "About me"). The shell
raises `MediaQuery.padding.bottom` to clear the bar: a screen that should scroll under it
(Today) pads its scroll content by `MediaQuery.paddingOf(context).bottom` instead of
wrapping itself in a bottom `SafeArea`.

**Today (`/`).** `TodayScreen` (`app/lib/today_screen.dart`) only composes cards each
feature's `*_presentation` package exports: the account feature's `ICloudSyncBanner`,
checkin's `CheckInCard` and `CairnWeekCard`, metrics' `TodayMetricTiles`, food_log's
`FoodTodayCard` (iPhone only, in the `TodayScreen.foodLog` slot under the tiles, with the
day's protein, carbs and fat from Apple Health, every source, on one line under its title;
`macrosEatenOn`, #232) and the
cravings feature's `CravingHomeSection` (iPhone only). Its header holds the date, a time-of-day
greeting, a bell to the notification center (iPhone only, below) and a gear that goes to Settings
(`settingsButton_header`). The Cal
AI PDF import is in Settings → "Cal AI import" (`CalAiImportCard`, #370), not on Today, Week or the + sheet.
**One Health prompt, never two:** `todayHealthPromptProvider(day)`
(`app/lib/cal_ai_health_card.dart`) picks the Cal AI card, the tiles' "Connect Apple
Health" pill (`TodayMetricTiles.onConnectHealth`, which `HomeRoute` wires to
`requestHealthAccess`) or neither, and both read it.

- The card shows only for screen 2's `calAi` or no answer (unreadable and still loading
  count as no answer), when it isn't snoozed, and when either Health hasn't been asked or
  it has and the window has no dietary energy.
- The pill shows only before Health's sheet (`notDetermined`), and only when the card
  isn't showing.
- **"Nothing from Apple Health this week"** (`HealthNudgeCard`, `app/lib/health_nudge.dart`,
  #342) comes ahead of the Cal AI card once the sheet was shown and the last 7 days have no
  steps and no active energy (`healthLooksOff`): HealthKit never says a read was denied, so
  nothing coming back is the sign. It opens the Health app (`x-apple-health://`), never the
  sheet; "Not now" hides it for 14 days (device-only file). Settings → Apple Health shows "Open
  Health" on the same rule.

**Today is one landscape, with no cards (#492).** `TodayCheckIn` (checkin_presentation) is the check-in and the
week in one scene: the header (the date, the bell, the gear) in the sky, the question as the title, the week's
promise under it, then this week's boulders and Charles standing on the ground, and the answers right below.
**The answers are always out** (`checkInButton_<status>`): one tap logs, the boulder settles, he shimmies, and
they become one quiet line (`todayAnswered`) with Change. There's no greeting, and no counts, letters or calories
beside the boulders. `SteadyLandscape` (`ui_kit`) draws the sky, the hill and the ground (`sky`, `hill`,
`bgScreen`) and paints the sky above the top edge too, for a pull past the top. The boulders scale down on a short
screen and with large text, and past 1.15× the quote moves under the answers. On Friday the ground is empty but
for today's place, with a link to keep last week's promise or make one, and no Share until there's a boulder. On
Friday and Saturday last week's stack stands small on the far hill and opens the recap. `CheckInModule`
(`/checkin/<date>`) still uses `CheckInCard` and `CairnWeekCard`.

**Under the scene, Today's sections have no box.** `SteadyFlatSections` (`ui_kit`) sits over the page, and a
`GlassCard` inside it is only its child: use `GlassCard` for a new section as usual, with its spacing and margin
from there. `SteadySectionTitle`, `SteadyRow` (a label, a value, a chevron when it opens something) and
`SteadyLink` are the pieces; don't add a card, a tile or a pill to Today.

**The quote of the day (#359)** is beside the boulders. `app/lib/daily_quote.dart` has a bundled list and
`quoteFor(day)`, a pure function of the local date: nothing fetched or stored. Quotes are public domain or
Charles's own, calm, nothing about weight, dieting or grinding; add new ones at the end of the list.
**Any PR that touches Today shows a
before and after screenshot** (the `pr-screenshots` skill).

**A metric's week and month (#345).** Today's rows ("So far today") and Week's rows for Eaten,
Burned and Steps have no bars: the number is in the metric's colour, with a chevron, and a tap (`openMetricDetail`) pushes
`MetricDetailRoute` (`/metrics/<eaten|burned|steps>`, top-level on the root navigator; any other
name goes home). It shows metrics' `MetricDetailModule`: Week (the app's Friday–Thursday week,
`weekStartFor`, like the week card; days still to come are empty slots) or Month (the 30 days
ending today), paged back with ‹ ›, a bar a day with the average line, a tapped bar's day,
highest, lowest and total, the week before (Week) or week by week (Month). Burned stacks active on
resting. Health is read live for the window (`healthDayTotalsProvider`, `mergeLiveHealth`), never
stored; a day with nothing is a stub, never a zero, and nothing is called a goal or a miss. The
Story card's tiles have none either (#505, `todayMetricTileRow`, for that card only): the same tiles as last week's card.

**Weight, and chips that open their week (#351).** `/metrics/weight` (`MetricDetailRoute` with
`metric: weight`; goes home where there's no Health, the Mac) shows metrics' `WeightDetailModule`:
the same Week | Month shape with a line through the days that have a weigh-in (days without one are
skipped, days to come are empty slots), the latest weigh-in and its change since the last one before
the period ("−1.2 lb since Wed, Dec 9": a signed number, no colour for up or down, no goal),
Highest / Lowest / Weigh-ins, the week before's average or week by week, and "Log weight"
(`LogWeightRoute`). Apple Health's weight, read live in the person's unit (`healthWeightUnitProvider`),
30 days before the period too for the change, never stored. Pure parts: `weight_detail.dart`; the
pieces both detail screens share: `metric_detail_parts.dart`. On the Week tab a Weight row under the
others (`historyWeightRow`) opens Weight on the current week. Every number on Every day (`/week/days`, `EveryDayModule`, #493)
is a button that opens its metric on the Friday–Thursday week holding that day with the day picked:
`EveryDayModule.onOpenMetric(metric, day)` and `onOpenWeight(day)`, `MetricDetailRoute.day` (`?day=yyyy-MM-dd`; a bad value is the current
week), `MetricDetailModule.initialDay`. Today's and Week's rows open the current week. A day with only a
weigh-in isn't in the list.

**The weekly recap (#453).** `/recap` (`WeeklyRecapRoute`, top-level on the root navigator, iPhone only) is how
the last finished Friday–Thursday week went: `WeeklyRecapPage` (`app/lib/weekly_recap_page.dart`) composes
checkin's `CairnWeekSummary` (`showHeading: false`) and that week's promise with metrics' `RecapAverageTiles` and
`RecapWeightCard`. It opens on Friday and Saturday only (`isRecapDay`) and goes home from Sunday, since the new week
matters more. The numbers are pure (`weekly_recap.dart`): averages leave out days with no value, and weight runs
from last Friday's weigh-in, or the closest to it, to this Friday's, or the latest. Health is read live over Today's
window, never stored. A tile opens its metric on that week with no day picked (`MetricDetailRoute.week`, `?week=`).
**The ways into it:** last week's stack on Today's far hill (`TodayCheckIn.onLastWeekRequested`), and
on the Week tab the same small stack plus a "How last week went" row (`MetricsHistoryModule.onOpenRecap`). All show
only while `weeklyRecapShows` (`app/lib/weekly_recap_entry.dart`: a recap day, and last week has something), so
they go at midnight on Saturday.
**Sharing last week (#458):** the recap's "Share last week" opens the `StoryShareDialog` with last
week's Thursday (Today has no such button since #492). For a day before this week the card's tiles are `RecapAverageTiles`
(that week's averages, no bars) and its weight is `recapWeightChange`: the recap's own weigh-ins, a percentage only,
"Friday to Friday" or "since Dec 19". This week's card draws the same tiles, with the day's numbers. `story_shared` has `week` (`this`, `last`);
the tap is `shareLastWeekFromRecap`.

**The Week tab is one landscape (#493).** checkin's `WeekLandscape` is the scene (`MetricsHistoryModule.scene`): this
week's boulders with each day and its answer in words beside them. Under it, plain rows: the recap (Friday and
Saturday), the week's numbers, "Workouts this week", then "Weeks before" (`WeeksBefore`, the earlier weeks as small
stacks) and "See every day" (`EveryDayRoute`, `/week/days`), where the day-by-day list went.

**The Week tab's numbers follow the same Friday–Thursday week (#457).** They average this week's finished days
(`finishedDaysThisWeek`), and say which ("Friday to Tuesday, 5 days"). Today is left out, since half a day pulls an
average down, so a Friday says there's nothing to average yet. The weight row's change starts at last Friday's
weigh-in, or the closest (`weightRowFigures`), like the recap's. `MetricsHistoryModule.today` is the app's today.

**The notification center (#480), iPhone only.** `NotificationBell` (`TodayScreen.notifications`, beside
the gear; Today only, always there, in a group or not) opens `NotificationsRoute` (`/notifications`,
top-level on the root navigator; home where `notificationsSupportAvailableProvider` is `false`). Both are
in the app layer (`app/lib/notifications.dart`, `notifications_page.dart`), since no feature may see
another's.
- **What happened, never what to do.** Waves, what the Groups tab says about their groups
  (`groupNoticesFor`, one source for both), estimates ready to check, the recap while it's open, and
  announcements Today already showed. Check-in, workout, reminder and Health prompts never go in.
- **It keeps no history.** `steadyNotifications` works each item out from what its feature already knows,
  and it leaves when that does. Something new to list is a new `SteadyNotification` with a stable `id`
  that holds no name.
- **The mark is a small tan stone** (`GlassIconButton.marked`): never a number, never red, so it isn't
  taken for iOS's badge. It shows while something listed wasn't seen; opening the screen marks everything
  on it seen. A wave already seen in its group and an announcement are never new.
- **In no group, it invites them to start one** (`NotificationsCopy.invite`), which is also its empty
  state. Groups that couldn't be read are not taken for none.

**The workout week (#294)** fills `TodayScreen.workouts` (under the tiles, above Food) with
workouts' `TodayWorkoutsCard`, and `MetricsHistoryModule.workouts` (under the Week tab's numbers)
with `WeekWorkoutsCard`. Both read `workoutWeekStateProvider(day)` (the plan, links and answers
plus Health's workouts, live, never stored); the app re-reads Health's workouts on every resume
(`recordedWorkoutsProvider`). They show only with a plan or a workout this week, never a streak
or "missed". **Past seven (#312):** a row draws one stone per workout up to seven; from eight Today's card
shows a number ("8×", "8 this week · 5 planned") and the Week tab a day's count inside its stone and
"8×" beside the row's name (`workout_count.dart`, one rule for both). The plan stays 1 to 7 a week; only
what's counted isn't capped, and the wording never says "extra" or "over".
The card's one question ("Did you get X in today?") saves a "yes" through
`workoutsControllerProvider`; "Not today" is in memory only (`WorkoutQuestionDismissals`).
Each answer is a `workout_answered` usage event (`TodayWorkoutsCard.onAnswered`, recorded by
the router). The card's "Plan" and the Week view's "Edit plan" push `WorkoutPlanRoute`.

**The dancing Story card (#316).** The Card tab has a Dance row: Still (default, today's PNG), Two-step, Hop,
Shimmy. A dance shares a 1080×1920, 3 s, 24 fps looping H.264 MP4: `renderDanceVideo` (`app/lib/story_video.dart`)
draws each frame of the real `StoryCard` (a `PosedTortoise` standing on the week card; `tortoiseDanceAt`, `ui_kit`,
pure and periodic) and hands it to `StoryVideoEncoder` (`steady/story_video`, `StoryVideoChannel.swift`,
`AVAssetWriter`, the encoder choice recorded in that file's header); the MP4 is a temp file deleted after the
share sheet. **Still only** with Reduce Motion on, with the weight change on the card (a dance beside a weight drop
reads as cheering it) and where no encoder is bound (the Mac). The tail is left off while he dances. `story_shared`
gains `dance` (`storyDances`). Stickers stay still pictures.

**Dance with Charles is in Share your week only (decided 2026-12-19):** its "Dance with Charles"
opens `/film` (dance_video, `danceFromShare`). The check-in card and Today's workouts card had it
from 2026-12-16 and no longer do.

**Stickers are paused (2026-12-15).** Nothing in the app opens the sticker sheet: the Card/Stickers
tabs, Today's "make a sticker" button and the check-in's "share a stone" button are unwired (the
code in `sticker_sheet.dart`, `sticker_art.dart` and the cards' callbacks stays, for later this
week). The Story card's dance picker (Still, Two-step, Hop, Shimmy) is back, with **Shimmy
picked on open** and the dance playing whatever the week card shows (weight change included).
Reduce Motion, or no video encoder (the Mac), gives the still card with no picker. The paragraphs
below describe the code as it is.

**Stickers (#314).** A sticker is a see-through PNG for the person's own photo in Instagram Stories
or any app: nine of them (`StickerKind`, `app/lib/stickers.dart`, pure: what each reads, and whether
it has anything to show: one with nothing is left out, never blank), drawn on the phone from `ui_kit`'s
tortoise and stones (`sticker_art.dart`, no image assets) and picked in `StickerSheet`
(`sticker_sheet.dart`: `StickerPicker`, which Share your week's **Card / Stickers** tabs hold, and
`StickerSheet`, its own dialog). **Four ways in (#315):** Share your week's Stickers tab
(`shareStickersTab`); Today's workouts card "Make a sticker" (`makeSticker`, only with a finished workout
this week and a callback; opens One workout); the check-in card's "Share a stone" (`shareStone`, after any
status, identical for logged, partial and skipped; opens Week stones); and the preview itself: tap copies,
hold shares. Features expose callbacks (`onMakeSticker`, `onShareStone`); `app_router.dart` wires and records them. **Copy** goes through `StickerPasteboard` (`sticker_pasteboard.dart`,
`steady/sticker`, `StickerChannel.swift`): the PNG as the pasteboard's one item, local only (no Universal
Clipboard) and expiring in 10 minutes; no Meta App ID (#33 stays deferred). **Share** reuses
`weekCardSharerProvider`. Left off on purpose: weight, cravings, coach text, streaks, "missed".
`sticker_copied` (`sticker` from `stickerLabels`, `way`: copy or share) is in `AnalyticsEvent` and PRIVACY.md.

**Logging a workout by hand (#341, tracking #344).** The + sheet has a "Log a workout" link
(`AddSheet.onWorkoutRequested`, shown only where `workoutsSupportAvailableProvider` is `true`;
food_log never imports workouts, `app_router.dart` wires it and records `addWorkout`). It opens
`LogWorkoutRoute` (`/workouts/log`, under `HomeRoute`, on the root navigator, home where the workout
week isn't bound), which shows workouts' `LogWorkoutModule`: the plan's items, else onboarding's
activities (`logWorkoutActivitiesProvider` in `app/lib/onboarding_workouts.dart`; workouts_presentation
never reads onboarding), then the workout types Health recorded in the last 90 days, then "Something
else" (the person's own name, or Apple's list), a day (today, or yesterday; never the future) and
optional minutes (1 to 1,440), then **Log workout** (`WorkoutsController.logWorkout`). **No calories,
estimated or typed, and nothing is written to Apple Health**; it says so on the screen, and says
"Apple Health already has one" (`alreadyRecorded`) before a save that would count twice. The route
pops with the stored `LoggedWorkout`, and the caller shows `showWorkoutLoggedBanner` (the saved foods'
banner's twin: "Logged Tennis", Undo, 6 s). A logged workout is a dashed stone like a "yes" on Today's
card and the Week view; with no plan it counts under "Workouts" ("2 workouts this week.") or "Other",
and **the "Plan your workout week" invite steps aside once anything is logged** (the card, which keeps
its "Plan" link, takes its place). The Week view lists each logged workout with a Delete that asks
once more. Screen name `logWorkout`; the usage event for a saved log and the PRIVACY.md and App
Privacy entries are #343's.

**Planning the week (#292).** Three routes, nested under `HomeRoute`, on the root navigator over
the shell, redirecting home where the workout week isn't bound: `WorkoutPlanRoute`
(`/workouts/plan`, `WorkoutPlanModule`, opened from Today's card, the Week view and Settings →
Workouts), `WorkoutLinksRoute` (`/workouts/links`, "What counts") and `WorkoutSetupRoute`
(`/workouts/setup`, `WorkoutSetupModule`, from Today's invite: why, Health's sheet for workouts
alone, then the plan with suggestions). Today's invite (`WorkoutSetupCard`, the
`TodayScreen.workoutSetup` slot, under Food) shows while there's no plan and it wasn't answered
"Not now" (`workoutSetupOfferedProvider`); **it and the workouts card never show together**: the
invite stands in for the card until there's a plan or it's put off (`TodayScreen`), and a slot
that shows nothing is left out of the column. After a save on the plan screen or the setup, the
router calls `workoutPlanSaved` (`app/lib/onboarding_workouts.dart`): `workout_plan_saved`
(`items`, `from: edit | setup`; onboarding's screen 5 sends `from: onboarding`) and About me's
activities rewritten from the plan (`activitiesFromPlan`), so the coach's About me follows it.

- **Plan item ids** have one scheme, `newPlanItemId` (`workouts_domain`):
  `w<microseconds>-<sequence>`, made by onboarding's screen 5, the plan screen and the setup for
  an item new to the plan. Never derived from a name or a workout type, so a new item can't pick
  up an old one's links or answers; an item keeps its id through every edit, which is what keeps
  its links and "yes" answers.
- **Workout type names** have one source, `workoutTypeName` (`workouts_domain`), for the plan
  screens, Today's card, the Week view and onboarding.
- **The reminder switches** (the plan screen, the setup and onboarding's screen 10) read what's
  stored (`readWorkoutReminderSwitches`) and save each flip at once through the reminders'
  controller (`changeWorkoutReminderSwitches`, `app/lib/workout_reminders.dart`). A switch moves
  only once it's saved; a no from iOS (or a failed save) leaves it off with a quiet line saying
  notifications are off. A saved change is `workout_reminders_changed` (`morning`, `evening`).

The tiles' empty-week text follows screen 2 too: `todayMetricsEmptyHintProvider` passes
metrics' `TodayMetricsEmptyHint` in, so metrics_presentation never sees onboarding.
"Today" is checkin's `checkInTodayProvider` (local
midnight of `checkInClockProvider`, which tests pin). The app root (`SteadyApp` in
`main.dart`) calls its `refreshToday` from a timer set for the next local midnight and on
every resume, so a screen left open overnight moves to the new day and its date-keyed
cards re-key. The coach nudge (§11) fills the `TodayScreen.coachNudge` slot:
`HomeRoute` passes coach's `CoachNudgeCard`, which renders nothing on the Mac and nothing
on the iPhone unless the weekly check-in is ready. The nudge's "Talk now" opens
`CoachWeeklyRoute` (`/weekly-check-in`, top-level on the root navigator, since both Today
and Talk to Charles open it; it redirects home on the Mac), after the consent screen when
consent isn't given.

**Announcements** fill the `TodayScreen.announcement` slot, floating above the tab bar (the
scroll view pads by the box's height while it shows): `AnnouncementBox` shows the first one
this device hasn't seen from `app/lib/announcements.dart` (each with a rule for who it's
for; food logging's (#235) is "iPhone, onboarding done, no food Steady saved in Apple Health"), once. Who they're
for is re-read on resume, after onboarding, after a promise is saved and after a food save
or edit. They ship with the release that brings the feature: no server, nothing fetched.
Adding one is documented at the top of that file.

**First launch (`/onboarding`).** Everyone sees onboarding once, 1.0 users included: no
`onboarding.json` reads as not completed. `SteadyApp` decides once per launch, in
`initState`, with `OnboardingLaunchCheck` (`app/lib/onboarding.dart`). It shows the flow
only when all of these hold:

- the platform's initial route is `/` (a cold start from `/checkin/<date>` opens the link,
  and onboarding waits for the next ordinary launch);
- the record says not completed. An unreadable file counts as done
  (`OnboardingRecord.whenUnreadable`). A storage failure, or a read slower than
  `onboardingLaunchReadTimeout` (1 s), means not this launch;
- Today is still on screen, with nothing pushed over it, when the answer arrives.

The first frame never waits: Today draws, and once the read answers `router.go` replaces
it with `OnboardingRoute`. There's no tab bar, and a system back has nothing to pop to.
Nothing re-checks after that one decision (no redirect runs on navigation), so leaving or
finishing never leads back into the flow during the session. Where
`onboardingSupportAvailableProvider` is `false` (the Mac, and tests that don't bind
onboarding), nothing is read, and `OnboardingRoute` redirects home.

`OnboardingRoute` wires `OnboardingModule`'s callbacks:

- `onFinished` and `onLeft` go to Today (`HomeRoute`). The module marks onboarding done
  before calling either.
- `onLeft(OnboardingStep?)` also sends `onboarding_exited` with the screen's code (`null`,
  after a failed read, sends `unknown`), and `onSourceChosen`
  sends `onboarding_source`, both through `analyticsProvider` (§1).
- `onHealthRequested` calls `requestHealthAccess` (§1).
- `onConsentRequested` is `_askCoachConsent` (below).

**The workout plan (#293).** Screen 4's one Health sheet already asks for workouts, and its
sample of Today gets a small workouts card. Screen 5's activity chips become the plan
(`WorkoutWeekScreen`): rows from the workout types Health recorded in the last 90 days
(`recordedWorkoutTypes`) with a suggested times a week, "—" meaning not in the plan (stored as
a link to nothing, so it isn't asked again); without Health, the chips add rows. It never asks
for days. `OnboardingModule` stays callbacks-only: `workouts` (`OnboardingWorkouts`: `load`,
`save`) and `onWorkoutRemindersChosen` are wired in `app/lib/onboarding_workouts.dart`;
`onboarding_presentation` depends on `workouts_domain` for the plan's shape only. About me's
`activities` come from the plan (`activitiesFromPlan`), and Settings → About me shows them
instead of chips while a plan exists. Screen 10's morning and evening switches (off unless already
on) show only when screen 5 made a plan, wired to the reminders like the plan screen's
(`onWorkoutRemindersChosen`, `onWorkoutRemindersRead`; "Planning the week", above).

**The promise and the evening reminder (#403).** Screen 9 is `PromiseScreen` and screen 10
`CairnReminderScreen` where `OnboardingModule.promise` (`OnboardingPromise`, callbacks only) is given.
Screen 10 also asks "How's today going so far?" (#512, `OnboardingCheckIn`): optional, saved at once through
Today's own `CheckInController`, and that evening's reminder still comes (`ReminderSettings.askAgainOn`), until they answer again.
Wired in `app/lib/onboarding_promise.dart`; without it, "Your first week" and the plain cairn show, with
the workout switches on screen 9. The reminder is on by default there and iOS is asked on "Go to Today"
only; finishing marks the promise and reminder announcements seen.

Screen 2's answer decides Today's Cal AI card and empty-metrics text ("Today", above).
Settings' "Cal AI import" card has the import for everyone (#370).

**About me (`/settings/about-me`, #172).** Every onboarding answer can be changed later:
Settings opens with an "About me" row (onboarding's `AboutMeSettingsCard`, shown only
where `onboardingSupportAvailableProvider` is `true`) that pushes `AboutMeRoute`, nested
under `SettingsRoute` in the Settings branch, so the tab bar stays and Settings is beneath
it, cold starts included. Where onboarding isn't bound (the Mac) there's no row, and the
route redirects to `/settings`. It shows `AboutMeModule`, which saves each edit through
`saveAboutMe` (never changing whether onboarding is done). **Today follows each edit
straight away:** `onboardingFoodTrackingProvider` (`app/lib/onboarding.dart`) is the one
read of the record that `todayHealthPromptProvider` and
`todayMetricsEmptyHintProvider` both derive from, and the route's `onAboutMeChanged`
invalidates it after every save. Today stays mounted in its own branch, so it re-reads at
once, with no relaunch. Anything new on Today that follows an answer should derive from
that provider too, not read the repository itself.

**The paywall (`/subscribe`, #183).** `PaywallRoute` (top-level, on the root navigator,
redirects home where `subscriptionSupportAvailableProvider` is `false`) shows subscription's
`PaywallModule` and pops with `true` once subscribed, `false` for "Not now". **Every way into
the coach goes through `_unlockCoach`**: the paywall first while the store says this Apple
Account has no active subscription (`readCoachNeedsSubscription`), then the consent screen
(`_askCoachConsent`) unless consent is given, so consent always comes after subscribing. The
ways in: Talk to Charles (`CoachHomeModule.lockedCard` gets `CoachSubscriptionCard` while
`coachNeedsSubscriptionProvider` is `true`, in place of the chat, the weekly card and "Turn on
your AI coach"; past sessions stay readable), the nudge's "Talk now", onboarding's screen 8, the
Settings switch and a session opened without consent. On a phone where the coach was used on
1.0 (`earlyCoachOfferProvider`, #188) and the build has `EARLY_COACH_OFFER_CODE`, the paywall
also shows `EarlyCoachOfferCard`: two weeks free, the code, and Apple's redemption sheet
(`redeemOfferCode`). **On a TestFlight or App Review install** (both sandbox, `testBuildProvider`)
the paywall adds "Continue free (test build)" under the whole purchase path, which unlocks until
the app closes (`testBuildUnlockProvider`); the request carries the install's signed
`AppTransaction` and the proxy lets it through (#308, steady-backend#23). App Store installs see
and send nothing new. Settings → Subscription
(`SubscriptionSettingsCard`) has the state, Manage, See plans and Restore. An unknown answer (no
store key, an outage) never locks the coach: the proxy checks the subscription itself (#182).

**Consent (`/coach-consent`).** `CoachConsentRoute` (top-level, on the root navigator,
redirects home on the Mac) shows coach's `CoachConsentModule` and pops with `true` for
"Allow and continue", `false` for "Not now". The app pushes it through `_askCoachConsent`
from every way into the coach: Talk to Charles's "Turn on your AI coach", the nudge's "Talk now"
(then `CoachWeeklyRoute` if allowed), a session opened without consent, the Settings
switch, and onboarding's screen 8. The feature never sees the route: each Module takes an
`onConsentRequested` callback, and the screens follow `coachConsentGivenProvider` by
themselves.

**Food estimates (`/food-consent`, #203).** An estimate (a photo or a description) is paid
and sends the meal to Anthropic, so it has the coach's two steps, with **its own consent**
(docs/technical_decisions.md, "Voice food logging writes to Apple Health, and is paid", items
5, 6 and 9; "Steady is the food log", item 6). **Every way into an estimate goes through
`unlockFoodEstimate`** (`app_router.dart`, public so #202 and #229's entry points call it
with `CoachEntry.foodEstimate`): it shares `_unlockPaid` with `_unlockCoach` (the paywall
while the store says not subscribed, an unknown answer never locks), then asks the food
consent (`_askFoodEstimateConsent`) unless `foodEstimateConsentGivenProvider` says yes.
`true` means go on to the estimate; `false` (either "Not now", or food logging unbound) means
stop. Adding by hand never goes through it.

- `FoodEstimateConsentRoute` (top-level, on the root navigator, redirects home where
  `foodLogSupportAvailableProvider` is `false`) shows `food_log_presentation`'s
  `FoodEstimateConsentModule` and pops with `true` for "Allow and continue", `false` for "Not
  now". Its copy is `FoodEstimateConsent` (`food_log_domain`); one consent covers photos and
  descriptions. Anthropic's retention terms are in full, as in PRIVACY.md, with a "Privacy
  policy" link.
- Settings → Food estimates (`FoodEstimatesSettingsCard`, shown only where food logging is
  bound): on goes through `unlockFoodEstimate`, off withdraws at once.
- The paywall lists food estimates (`PaywallCopy.foodEstimates`) only where food logging is
  bound (`PaywallModule.foodEstimates`).
- The limit-reached copy is `foodEstimateLimitReachedCopy(failure, otherLimitReached:)`
  (`food_log_presentation`), from a `FoodEstimateRateLimitedFailure`: which limit, the reset
  in local time, and what still works.
- Usage events: `food_estimate_consent_closed` (`from`, `given`), and `paywall_closed` with
  `from: foodEstimate` or `settingsFoodEstimates` (`CoachEntry` covers both paid features).

**Logging food (`/food/log`, `/food/entries/<id>`, `/food/review/<id>`, #202, #231).** All
three are nested under `HomeRoute` and redirect home where `foodLogSupportAvailableProvider` is
`false`.

- `FoodLogRoute` (`/food/log?start=byHand` opens at Add by hand) is on the root navigator
  over the shell, like `CravingRoute`. It shows `FoodLogModule`: describe a meal (typed, or
  said through the iPhone's own speech-to-text, `foodSpeechRecognizerProvider` bound to the
  app's `speechRecognizerProvider`), Estimate (through `unlockFoodEstimate`), review every
  item, Save to Apple Health; or add it by hand, free. The flow is `FoodLogFlow`
  (`estimateMeal`, `saveMeal`, `addFoodByHand`).
- `FoodPhotoRoute` (`/food/photo`, #230) is on the root navigator over the shell too, and
  is opened only after `unlockFoodEstimate` says yes, so the camera never opens for someone
  who isn't subscribed or hasn't agreed. It redirects home unless `foodPhotosAvailableProvider`
  (food logging and all four photo providers bound). It shows `FoodPhotoModule`
  (`FoodPhotoFlow`: `checkFoodCamera`, `allowFoodCamera`, `pickFoodPhoto`, `useFoodPhoto`,
  `retakeFoodPhoto`, `estimateFoodPhoto`). Before iOS's camera sheet, Steady's own screen says
  why; **the permission is asked whenever iOS doesn't say allowed** (iOS can report denied
  before any sheet): after that line when Steady hasn't asked on this install, and quietly,
  at most once per opening, when it has. Turned off, it says where to turn it on, and Photos (the
  system picker, no photo-library permission) still works. The camera is let go when the app
  leaves the foreground and opened again on return. The shot (or the picked photo) is shrunk
  to at most 1.15 megapixels, EXIF and GPS dropped (`foodPhotoSize`, `ImageFoodPhotoShrinker`),
  shown with an optional line ("I ate half"), and Estimate goes back to Today like a described
  meal (`estimateMealInBackground` with the JPEG). "Describe it instead" replaces it with Log
  food. Up to 5 photo
  estimates a day (`foodPhotoDailyLimit`, the proxy's `FOOD_PHOTO_DAILY_LIMIT`), counted apart
  from the 15 described ones; past it, the meal's row on Today says so like any limit
  (`foodEstimateLimitReachedCopy`), and describing it still works.
- **Every estimate goes out under a `PendingEstimate`'s id** (`pending_estimates.json`,
  recorded before the request, `PendingEstimate.estimateRequest`), so Try again, or a resend
  after a relaunch, is one request to the proxy.
- **Estimates run in the background (#231).** Estimate records the meal and goes straight back
  to Today (`onEstimateStarted`); nobody waits on it. `PendingMeals` (`food_log_presentation`,
  keepAlive) owns the queue: `estimateMealInBackground` (MealEstimateStarted),
  `resumePendingEstimates` (PendingEstimatesResumed, at launch and on every resume, for meals
  with no estimate yet), `retryMealEstimate`, `discardPendingMeal` and `markMealReviewed`.
  Each request runs under `FoodBackgroundWork` (iOS's `beginBackgroundTask`, about 30
  seconds). Today's card shows each pending meal as a row in time order, never counted in a
  total: estimating (the stages, a skeleton), ready ("About N cal. Counts once you
  check it", Review), nothing found (Add by hand, Discard) or failed (why, Try again, Add by
  hand, Discard). A failure is kept in memory only; one that happened while the app was in the
  background (offline, server) leaves the meal estimating, and it's sent again on resume. A
  meal from before midnight still waits on Today's card, with its day ("Yesterday, 11:30 PM").
  If the store can't take a review or a discard, the meal still leaves Today and its review
  won't open again (`hasLeft`, so it's never saved to Health twice); the write is retried on
  each resume. An estimate the store can't keep shows as failed, with Try again.
- **Ready, with items: a banner on screen, a notification off it.** In the app,
  `FoodEstimateReadyBanner` (laid over every screen by `ShadcnApp.router`'s `builder` in
  `main.dart`) says "Your lunch estimate is ready" with Review. Off screen, a local
  notification (`FoodEstimateNotifications.notifyReady`, never a server push) says the same;
  a tap opens the review (`takeOpenedMeals`, `mealsOpened`). Reviewing, discarding or the
  meal expiring withdraws both. A "not food" answer, or a failure, never notifies.
- **The notification permission** is the same one the check-in reminder uses. After the first
  Estimate, the app asks once with its own line first (`askEstimateNotificationsOnce`, "Not
  now" is remembered natively); whenever the status isn't allowed and it hasn't asked, it
  asks, since iOS can report denied before anyone was asked.
- `FoodReviewRoute` (`/food/review/<mealId>`, on the root navigator) shows `FoodLogModule` at
  `FoodLogStart.review`: the meal's items to check, time defaulting to when it was described,
  then Save to Apple Health. A meal that's gone (reviewed, discarded, expired) says so.
  Add by hand from a row opens Log food with `replacing`, and the meal is discarded once the
  food is saved.
- Each save asks Health's write permission the first time (`requestFoodWriteAccess`, wired
  as `onHealthWriteRequested`), then `_refreshFoodReaders` re-reads Today's food and the
  live Health totals, so the tile and the card change at once.
- An item of 0 calories (water, black coffee) shows on the review as "No calories, so it
  isn't saved." and is left out of the save: Health takes at least 1 per entry, and Steady
  never rounds a number up.
- `FoodEntryRoute` (inside the Today tab) shows `FoodEntryModule`: Edit rewrites the entry
  in Health, Delete removes it (asked once more).
- Today's card is `FoodTodayCard`, compact for screen 2's `calAi`
  (`todayFoodCardCompactProvider`, from `onboardingFoodTrackingProvider`).
- **Saved and recent foods (#237).** Log food's review and Add by hand have a "Save for next
  time" switch and name (`SaveFoodField`); a meal of several items saves as one food
  (`combinedFoodDraft`), and only once Health has the meal. The + sheet's
  `SavedFoodsSection` lists saved foods (A–Z) and recents (`recentFoodsOf`: Steady's own Health
  food samples from the last 30 days, read through `steadyFoodEntriesBetween`, merged by name
  and amount, up to 8, hiding any that match a saved food). One tap logs it at the picked
  amount (`FoodPortion`: ½, 1, 1½, 2) straight to Health (`QuickLogController`, asking for
  write when it isn't allowed), closes the sheet and shows the undo banner
  (`showFoodLoggedBanner`, 6 s), whose Undo deletes those samples. Its Edit, and Settings →
  Saved foods (`SavedFoodsSettingsCard`), open `SavedFoodsRoute` (`/food/saved`, under
  `HomeRoute`, on the root navigator; redirects home where food logging isn't bound). Editing
  a saved food never changes past Health entries.
- `food_logged` (`method`: voice, typed, photo, manual, label, barcode, search, saved or recent;
  `items`; `edited`) is recorded by `FoodLogFlow` and `QuickLogController`; the buttons are
  `openFoodEntry` (the card) and `addSheet`, `addPhoto`, `addDescribe`, `addSearch`, `addBarcode`,
  `addLabel`, `addByHand` and `addCraving` (the + and its sheet),
  `foodPhotoLibrary` and `foodPhotoDescribeInstead` (the photo screen), plus
  `reviewFoodEstimate` (a row), `reviewFoodEstimateBanner` (the banner), `estimateByHand` and
  `unlockFoodEstimate` (a row's Try again when the estimate needs the subscription).
- **Read a label (#239) is free**: no model call, no estimate consent, no limit, and
  nothing goes to Steady's server or Anthropic (only the anonymous `food_logged` event, if
  usage sharing is on). `FoodLogRoute(start: FoodLogStart.label)` opens the camera at once (closing it
  closes the screen). `FoodLogFlow.readLabel` (LabelRead) → `FoodLogLabelRead`: the panel's
  per-serving numbers in `FoodItemForm`, anything unread blank and named, then the servings
  picker (halves, or the whole package) → `chooseLabelServings` (LabelServingsChosen) → the
  same review, `source: label` (no "about", "Read from the label on this iPhone. Check the
  numbers before you save."); Back returns to the label step with the person's numbers.
  `parseNutritionLabel` (`food_log_data`, pure) leaves anything it can't read `null`, never
  a guess; its test set is real Vision output from Open Food Facts panel photos
  (`nutrition_label_eval_test.dart`, `scripts/label_reader_eval/`).
- **Scan a barcode (#238) is free**: no model call, no estimate consent, no limit. The barcode's
  number goes straight to Open Food Facts, with the request's usual metadata: a User-Agent
  naming Steady and the repo (never a person's address), and the IP address any server sees;
  no account, no identifier (API v2, `OpenFoodFactsProductLookup`:
  `GET /api/v2/product/<code>?fields=…`; 10 s timeout; offline, timeout and server errors,
  including a 200 that's neither found nor status 0, are `ProductLookupFailure`s; a 404 or
  status 0 is "not found"). A product at 0 calories gets the not-found choices
  (`productHasSavableAmount`).
  `FoodLogRoute(start: FoodLogStart.barcode)` opens the scanner at once (closing it closes
  the screen). `FoodLogFlow.scanBarcode` (BarcodeScanned) → `FoodLogScanning` (scanner, then
  lookup) → `FoodLogProductFound`: the amount step (`ProductAmountStep`), by servings when a
  serving's values are known (as recorded, or per 100 g × `serving_quantity`), else by
  weight (g, or mL for a drink), plus the whole package when `product_quantity` is known →
  `chooseProductAmount` (ProductAmountChosen) → the same review, `source: barcode`, with
  "Product data: Open Food Facts" (ODbL; also Settings → About, `app/lib/about_card.dart`).
  `FoodLogProductMissing` (not found, no calories, a lookup or scanner failure) offers Read
  the label, Describe it, Scan again and, for a failed lookup, Try again
  (`retryProductLookup`). `_prepared` values (made up with milk or water) are never used.
  The lookup's tests replay real Open Food Facts replies recorded with the app's request
  (`food_log_data/test/fixtures/open_food_facts/`).
- **Search foods (#285) is free**, like a barcode: no model call, no estimate consent, no
  limit. `FoodLogRoute(start: FoodLogStart.search)` opens `FoodSearchStep`: as the person types,
  the saved and recent foods whose names match (`foodNameMatches`, on the phone;
  `SavedFoodsSection(query:)`, one tap to log, then `onQuickLogged`: the screen closes with the
  undo banner). **Open Food Facts is searched only on submit** (`FoodLogFlow.searchFoods`,
  FoodsSearched): it allows about 10 searches a minute per address and says not to search as
  people type. `OpenFoodFactsFoodSearch` sends the text, English plus the device's language,
  20 hits and only the fields a row needs to Search-a-licious (`GET
  https://search.openfoodfacts.org/search`), under the barcode lookup's User-Agent; hits with no
  barcode or no calories are left out, brands lose their `xx:` tag, and errors are the
  barcode's `ProductLookupFailure`s. Each row shows its brand and calories (a search for
  "banana" also finds candy). A product picked (`chooseSearchedProduct`,
  SearchedProductChosen) is looked up by its barcode (`productLookupProvider`, one product read
  per tap), then the barcode's amount step and review, with no Scan again; Back returns to the
  results. `food_logged`'s method is `search`. Its tests replay real replies
  (`food_log_data/test/fixtures/open_food_facts/search/`). Ships in 1.2.0 (decided
  2026-12-12).
- Log food opens from the + sheet (#229); Today's card has no button of its own, and its
  empty text points at the +. For Cal AI, Today's card shows only meals logged here. Steady
  competes with other food trackers (2026-12-12): no copy tells people to log elsewhere, or
  that they needn't log here.

**Groups (`/groups-consent`, #409).** `GroupsConsentRoute` (top-level, on the root navigator,
redirects home where `groupsSupportAvailableProvider` is `false`) shows `GroupsConsentModule` and pops
with `true` for "Agree and continue", `false` for "Not now". Start and Join open it before anything
else. Its copy is `GroupsConsent` (`groups_domain`), the same facts as
`docs/PRIVACY.md`, "Groups": change them together, and **bump `GroupsConsent.currentVersion` when
what's sent, kept or shown changes materially**. Someone who agreed before then sees
`GroupsConsent.changed` on the Groups tab and one announcement on Today (`groupsChangedAnnouncement`):
both need new words, and the announcement a new id. Agreeing sends their week at once.

- **Who the person is** is `GroupsMemberRepository`: `createMember(name)`, `renameMember(name)`,
  `deleteMember()`, `memberId()`. The secret never leaves `groups_data`. Creating with a member
  already stored tries that one first, so a banned secret is never replaced (`GroupsBannedFailure`,
  with the code to quote); only a member the server no longer knows is. If the Keychain can't save a
  new member, it's deleted from the server again.
- **`GroupsClient`** makes the requests. Creating a member goes through the shared `SteadyProxyClient`
  (App Attest) with the name and nothing else, never the subscription. Everything else is
  `send(method, path, credentials:, needsConsent:)`, over its own HTTP client, so it never waits behind a
  coach reply. New groups endpoints (#410 to #414) use `send`, with IDs and codes in the body, never the
  URL, and `needsConsent: true` unless they only delete.
- **Consent is read before every request and again right before it's sent.** Deleting is the one
  exception, and it works while Groups are switched off. It clears the Keychain only once the server
  confirms; "no such member" counts, since that's what a retry after a lost answer gets.
- **`GroupsFailure`** is sealed, one per thing a screen says differently: offline, turned off, wrong
  or expired code, group full, at the group limit (the number is the server's), not in that group any
  more, someone else gone from it, no longer a member at all, banned, name refused (theirs or the group's), too many tries, not
  whoever runs the group, a working code that isn't on this iPhone, server, storage.
- **The Groups tab (#431)** is `/groups` (`GroupsRoute`) and `/groups/<id>` (`GroupRoute`), siblings with
  one page key: the same `GroupsHomeModule`, changing in place. It shows "Check in with friends", or their
  groups along the top (the first unless the route names one) with a + for Start and Join, and the picked
  group (`GroupView`) under them. It reads the groups again when the tab comes back up and on resume; a
  read that fails keeps them on screen. Anything that leads to a group goes to `GroupRoute`.
- **Over the tab (#410):** `/groups/start` and `/groups/join` (pushed, so Back returns to the same group) and
  `/groups/<id>/invite`, on the root navigator.
- **Starting and joining send `today`**, the date where the person is: friends see their stones from then on.
- **Start and Join open in this order** (`GroupEntryGate`): consent, then their groups read again, then
  the limit or a ban, and only then a form. The limit's number is always the server's.
- **Trying again never makes a second member or group.** `StartGroupController` sends a name once, and
  after an offline or server failure reads `myGroups` before it starts anything: `startGroup` isn't safe to
  repeat. Join is. Text that can't be a code sends nothing.
- **Opening the invite never turns off a working code.** The server sends a code once and keeps a hash, and
  a new one replaces the old, so `HostedGroupsRepository.invite` keeps the current one in the Keychain
  (§8) and shows it again while its expiry matches the server's. A working code that isn't on this iPhone
  is `GroupsInviteElsewhereFailure`, and only "Make a new code" (`makeInvite`) replaces it.
- **Stones and waves (#411).** `GroupsWeekSync` runs at launch, on resume, after every check-in
  (lock-screen answers too) and after starting or joining (`startGroupsWeekSync`,
  `app/lib/groups_sync.dart`). It asks for their groups, which is also what the server counts as opening
  Steady, so it runs in a week with no stones; then it sends the whole Friday to Thursday week. **A skipped
  day can't be sent**: `GroupStone` has no value for it. It's left out like an unanswered one, which takes
  its stone back. A failed send is dropped and the next run sends the week again; a check-in that can't be
  read stops the run, since leaving it out would remove its stone. It goes whole
  whenever they joined, with `wholeWeek: true` (#477): friends see it from the Friday of the week they
  joined, and the server shows no earlier week. Until it has had that field from someone, it shows them
  from the day they joined, which is what consent version 1 (1.4.0) said.
- **`GroupWeekView`** shows everyone's boulders standing on ground (`GroupShelves`, `PersonCairn`, #493): three to
  a shelf, as many shelves as it takes (three for eight people), fewer across with large text. Tapping a friend's
  stack opens the wave sheet, which shows that stack too. The person is first, then by when they
  joined, never by how much. It's the server's answer, their own stack too. No total, no ranking, and a day
  with no stone is "no stone", never "missed" or "skipped". When it can't be read, the last one stays with
  its time (`LastGroupWeeks`, never written down).
- **Waves:** one a day to each friend. Wave opens `showWaveSheet` (#470, #473): one of eight set lines (`WaveLine`)
  or one sticker (`WaveSticker`: "Yours", `yourStickersProvider`, then the ten Better together ones everyone
  has), never both, or nothing, never typed. Changing tabs unpicks, since a wave can't be taken back. A locked
  sticker is never shown, counted or hinted at.
- **Unlocking (#474).** One sticker every seven stones (full and partial alike, gaps set nothing back) from
  the day before `MyGroups.memberSince`, in `WaveSticker.unlockOrder`, and Full cairn once for the first
  Friday to Thursday week with a stone every day: `stickersEarned` (`groups_domain`, pure). `StickerUnlocks`
  works it out in each `GroupsWeekSync` run, so only for someone in a group, and keeps it for good in
  `stickers.json` (device-only, §7); deleting group data forgets it. `NewStickers` (`app/lib/new_stickers.dart`)
  wraps Today and shows `NewStickersSheet` once, after the stone and the shimmy (`stoneLandingProvider`),
  never after "Not today". "Choose a friend" opens a group, where the wave sheet starts on the new one
  (`stickerToSendProvider`). A new pack goes at the end of `unlockOrder`, its IDs on the server first, like the cozy pack (#475), which Charles mentions once on Today (`cozyPackAnnouncement`) to people in a group (`groupsNoticesProvider`'s last read, no request). A `WaveExtra` ID this version doesn't know is a plain wave, never an error. The
  words match steady-backend's `src/groups/wave-extras.ts`: change both. Received ones are read for today
  and yesterday (a friend's clock can be behind). The group's week shows one only on the day this iPhone
  first read it (`ReceivedWave.noticedOn`), with what came with it under it (#471: `WaveExtraView`, the
  line, or the sticker, `WaveSticker`, drawn by the `CharlesSticker` of the same name); the notification center (§5) lists it that day and the next, with the line's words or "Sent you a sticker", and
  its "Wave back" sends a plain wave. Today has only the bell. The Week tab has nothing about groups.
- Someone banned is never offered Start or Join: `GroupsBannedView` has the code to quote and
  `groupsContactEmail` (`app/lib/groups_links.dart`, the address in PRIVACY.md).
- **Invite links (#413)** are `https://jnnabugwu.dev/steady/join#K7QM-4XRD` (`groupInviteLink`,
  `app/lib/groups_links.dart`), shared with the code. iOS hands one to Flutter after the first frame,
  launching or running, and **`SteadyApp` takes it before go_router does** (`didPushRouteInformation`), so
  the code is never in a location, a screen name, a log or an error: only in Join's extra (`InvitedCode`)
  and its field. `openGroupInvite` closes a sheet or dialog, then goes to Join over the Groups tab, or
  pushes it over a full-screen flow or onboarding, so nothing half entered is lost. It never joins. A bad
  code opens an empty field. If the first frame takes over 3 seconds, Flutter's engine sends the link
  back to Safari, so don't add slow work before `runApp`. The website's repo has the page (`web/steady/join.html`) and the association.
- **Managing (#412)** is `/groups/<id>/manage` (`ManageGroupModule`) and `/groups/<id>/rules`, over
  `GroupsManageRepository`. Everyone changes their own name there, one name in all their groups
  (`renameMember`), reports a name and leaves; whoever runs the group also renames it, turns off the code,
  removes someone, and picks the time away and who takes over. What people are told once (left for being
  away, a changed name, "You run this group now.", a group that's gone) is `GroupsNoticesView` at the top of
  the tab, never saying who did it. Settings → Groups (`GroupsSettingsCard`; other rows go in `children`)
  has "Delete my group data", which needs no consent and works while Groups are off; afterwards the consent
  is taken back, so joining again asks again. The rules are word for word from
  `docs/technical_decisions.md`; a test compares them.
- **Wave notifications (#414)** are the only ones a server sends. `WaveNotificationsSync` keeps this
  iPhone's push token on the server only while the switch is on, iOS allows notifications, the consent is
  current and they're in a group; it runs at launch, on resume and after a start or join, says nothing when
  it fails and tries again next time. A new way to leave a group or delete the member invalidates
  `myGroupsProvider` or calls `syncWaveNotifications()`, so the iPhone forgets the token too. Steady's own
  screen (`/wave-notifications`) comes once, after the first invite's Done or the first join, and not at all
  where iOS already allows notifications. The switch is `WaveNotificationsSettings`; a tap goes through
  `openWavedGroup`. **Never log the token.**
- **Usage events (#415)** are `group_created`, `group_joined` (`with`: link or code; not for a group
  they were already in), `sticker_unlocked` (nothing with it), `group_left` (their own choice only) and `wave_sent` (`with`: nothing, line or sticker), recorded by the
  controllers when the server says yes. Never a name, code or ID, of anyone or any group.
- **Not in the data export**, group names included: names are other people's too, and the person's own
  stones are already in it as check-ins (`docs/technical_decisions.md`, "Groups: usage events, the
  export and the release").
- **Charles announces it** on Today (`groupsAnnouncement`) to people with no member in the Keychain.
- Debug builds talk to Preview, where Groups are always off, so the first real check is a TestFlight
  build.

**App shell.** `main.dart` builds `ShadcnApp.router(theme: steadyTheme, routerConfig:
ref.watch(routerProvider))` and adds no Material localizations delegate. **Decided
(2026-10-22): feature screens use `shadcn_flutter` / `ui_kit` widgets only, never
Material.** No `package:flutter/material.dart` import in any feature or app `lib/` (the
only one left is the `rag_kit` plugin's generated example app). Steady's tokens reach a
screen through `steadyTheme` and `ui_kit` widgets; a Material widget reads neither.
`CheckInModule` is built this way: shadcn `Scaffold` + `AppBar` around checkin's
`CheckInCard` (a `GlassCard` with a `StatusOptionTile` per status) and `CairnWeekCard`
(a `GlassCard` with the week's `CairnWeek` and `CairnLegend`), and `ui_kit`'s `SteadyLoading`
while loading (the progress bar on each card, and each card's skeleton on a first read). It
needs a `ShadcnApp` ancestor and no Material ones;
its widget tests wrap it in `ShadcnApp(theme: steadyTheme)`. Decision record:
`docs/technical_decisions.md`, "Feature screens are shadcn-only".

**Colors come from the theme (#488).** Screens read `context.steadyColors` (`SteadyPalette`) and
`context.steadyType`, never `SteadyColors` or a `SteadyType` style: those are the fixed dark values, for
Charles, the cartoons and the stickers. A painter takes its colors as arguments and compares them in
`shouldRepaint`. `app/test/theme_colors_test.dart` fails on a fixed color in a screen, a `Color(0x…)`
included. Each color has a dark and a light value (`SteadyPalette.dark`, `.light`); `ui_kit`'s tests hold
both to 4.5:1 for text. Pick by job: text on teal is `onAccent`, behind a dialog `scrim`, behind a sheet
`sheetScrim`, a faint line or fill `overlayTint(alpha)` (white on dark, ink on light), a skeleton block
`placeholder`. **Light from 6:00 AM, dark from 6:00 PM (#489)**, on by default and
whatever the iPhone is set to; Settings → Appearance turns that off for Match iPhone, Light or Dark
(`app/lib/appearance.dart`, `AppearanceCard`; `appearance.json`, device-only, read before the first frame).
`appLookProvider` owns the timer and the one-second fade (`SteadyLook`, at once with Reduce Motion or after
being away); a camera screen holds the change until it closes (`keepsLook`: add a new one there). Tests are
always dark unless they bind `launchAppearanceProvider`, and pin `appearanceClockProvider`. `SteadyAppearance` carries it above every dialog
and sheet, with the status bar's text. Shared pictures and the camera for Dance with Charles are wrapped in
`SteadyAlwaysDark`. A `ui_kit` golden runs in both looks (`goldenLooks`, `goldenPath`). Corners are
`SteadyRadii` only, 4, 8, 16 or 32 (#490), and a dialog is a `SteadyAlertDialog`.

**Loading (decided 2026-12-07, built in #227 and #228).** Every wait the person can see
shows a progress bar (`SteadyProgressBar`) and, where content is coming, a skeleton shaped
like it (`SteadySkeleton`), both in `ui_kit`: real progress or an indeterminate bar, never a
made-up percentage; nothing for the first 300 ms; a refresh keeps the content and shows only
the bar. Screens write it once as `SteadyLoading(loading:, label:, skeleton:, child:)`, with
`child` `null` until there's content. No screen uses a spinner (`CircularProgressIndicator`);
new screens don't either. Rules and timing: `docs/ux_practices.md`.

**Boulders (#491).** A day in a cairn is a grey boulder drawn in code (`Boulder`, `ui_kit`): a lit top, a
shaded side, and specks and a crack only when it's big enough. How the day went is its **size and grey, never a
color**: Partly is smaller, "Not today" smaller still and darker (still a boulder, never a gap), tonight's a dashed
outline until it's answered and then a slightly different grey. An earlier day with no answer has no boulder, only a
faint place; the ones above settle onto what's there, inside a height that never changes (`CairnWeek.stackHeight`).
**The shape comes from the date** (`boulderSeed(day, who:)`), so a past week never changes: pass
`CairnWeek(seed: boulderSeed(firstDay))`, and don't touch the outlines or the random numbers in `boulder.dart`
without knowing it redraws everyone's past. Friends' stacks have a stone color each, seven so no two in a
group match (`context.steadyColors.boulderTints`): it says who, never how a day went. Your own is plain grey. Workouts from Health are boulders too (`WorkoutStone`, `WorkoutCell`). Charles's three stones,
the stickers and the app icon keep their colors.

**The mascot (#176).** `SteadyTortoise` (`ui_kit`) is the "Cairn carrier": a tortoise
carrying the icon's three stones (tan, mauve, blue), drawn with a `CustomPainter`, no Rive
or image assets. Its colours are `SteadyColors.mascot*` tokens plus existing ones. It takes
a `size` (its height) and `stones` (0–3); a stone added drops into place, and just appears
with reduced motion. Below 48 px it drops the stones (the small form). It has one
semantics label. One calm expression only: never sad, the stones never fall, and no streak
or weight imagery. `stoneRect` and `TortoiseStone` let a screen move a stone by hand and
land it where the tortoise carries it. Onboarding's screen 1 does that (`FirstStone`: the
first stone lands on its back), and screen 10 sets the tortoise beside the cairn. The
header's small `OnboardingCairn` stays on screens 1–9; screen 10's header keeps only its
height, since the full cairn is in the body.

**Charles's stickers (#472)** are `CharlesSticker` and `CharlesStickerArt` (`ui_kit`, `src/stickers/`): all
60 that were designed, drawn from the mascot's shapes with no image files or fonts. `StickerPen` draws each
twice, first fat and white for the die-cut edge. Add one by adding its enum value and its function in
`sticker_art.dart`, from the parts in `sticker_parts.dart`. The first 26 (Better together, ten to unlock,
Full cairn, the cozy pack) are the ones #473 to #475 use; the rest wait for later packs, and nothing
in the app offers them. Not the paused photo stickers (`app/lib/stickers.dart`).

**He stands beside this week's boulders on Today, and on the check-in screen's card** (`CheckInTortoise`,
checkin_presentation), and does one 3-second Shimmy after each saved check-in, the same for logged,
partial and skipped. With Reduce Motion on he stays still.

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

Every feature's `_data` package that needs persistence talks to SwiftData, marked
CloudKit-backed (one deliberate exception: cravings, below), so sync across iPhone and Mac happens automatically — no custom sync
protocol, no conflict resolution code, no backend involvement (see `steady_product_overview.md`
§2 for why this was chosen over building sync through FastAPI).

**Where this stands.** The shared `DailyMetric` store is live in SwiftData:
`packages_native/daily_metrics_store` holds `DailyMetricRecord` (`@Model`) behind the
`steady/daily_metrics` MethodChannel, and `SwiftDataDailyMetricRepository` in
`daily_metrics_data` is its Dart side (§8). **CloudKit sync is on.** The native store
syncs only when Info.plist `SteadyCloudKitEnabled` is true *and* `SteadyCloudKitContainer`
names the iCloud container; otherwise it opens with `cloudKitDatabase: .none` and never
touches CloudKit. Both Info.plists set `SteadyCloudKitEnabled` to `true` and
`SteadyCloudKitContainer` to `iCloud.com.jmagic.steady`, signed with team `UXZV3C926U`
(iCloud/CloudKit and push entitlements on both targets), so the iCloud banner below is
live. Builds run from Xcode use the CloudKit development environment;
TestFlight and App Store builds use production, which needs the schema deployed first
(`docs/cloudkit_schema.md`). SwiftData set the
deployment targets to iOS 17 / macOS 14. The interim JSON file store
(`FileDailyMetricRepository`) is no longer live: it's only a migration source, read once
at launch by `migrateFileStore` (`main.dart`) and then renamed to
`daily_metrics.json.migrated`.

**Apple Health values never enter the synced store.** App Store guideline 5.1.3(ii) bars
storing personal health information in iCloud, so steps and active/basal energy are read
live from HealthKit on the iPhone and shown there, never written to `DailyMetricRecord`.
The record's `caloriesBurnedActive`, `caloriesBurnedBasal` and `steps` attributes stay in
the schema (CloudKit's production schema is additive-only), but Apple Health values aren't
written to them. Calories eaten from Health (dietary energy) follow the same rule, and are
read split by source (#199): **calories eaten = (Health, other apps) — or, when that's empty,
the PDF import's `caloriesEaten` — + (Health, Steady's own entries)**
(`HealthDayTotals.caloriesEatenWith`). So on the iPhone, other apps' total (Cal AI writes
there) wins over a PDF-imported day's value (#138), and food logged in Steady adds to
whichever the day has, so a logged snack can't hide an import. It's applied in memory only
(`mergeLiveHealth`, the cairn, the Story card, and `BuildCoachWeekContext` for the coach),
never written to that field, which holds only what a PDF import wrote. Food logged in Steady
is written to Health itself (§1), never to `DailyMetricRecord`, CloudKit or a file. The Mac shows calories eaten (Cal AI PDFs) and check-ins only; the
coach runs on the iPhone, where the Health data is (§11). Decision record: `docs/technical_decisions.md`,
"Health data stays on the iPhone (App Store 5.1.3)".

**The hosted coach: sent for inference; Steady's proxy stores no request or response
bodies.** A coach reply sends, for that reply only, to Steady's proxy (`jnnabugwu/steady-backend`) and on to Anthropic: the week's check-in statuses, calories eaten (Apple
Health's, or a Cal AI import's), steps and active/resting energy from Apple Health, the
week's craving check-ins (count and time of day; in the weekly session also what was behind
them) and what the person types. Only after the person agrees on the consent screen, and
never once they turn the coach off in Settings → Charles: every request checks
`coachConsentGivenProvider` first (§11, "Consent"). What doesn't change: transcripts and
summaries are **stored** only on the iPhone (`coach_sessions.json`, below and §11), the
proxy keeps no request or response bodies (metadata-only logs), nothing goes to Steady's
CloudKit container, and the export is the same. That keeps 5.1.3(ii) (no health information
in iCloud storage); sharing with a third-party AI is what 5.1.2 asks apps to disclose and get
explicit permission for, and 5.1.3(i) limits health data to health management, never
advertising. Anthropic's terms for API data (standard terms, no zero data retention): inputs
and outputs are deleted within 30 days, never used for training without express permission,
and kept longer only if its automated trust and safety systems flag a conversation (up to two
years) or the law requires it. `docs/PRIVACY.md` and the consent copy say so, with the
sources linked in PRIVACY.md. Decision record: `docs/technical_decisions.md`, "The coach uses a hosted model".

**No security-rules layer, by design.** The generic starter's Firestore section spends a
full section on role-based rules because it has two roles (staff/admin) reading a shared
collection. Steady has one user and CloudKit's private database is scoped to that user's
iCloud account automatically — there's no equivalent trust boundary to write rules for.

**Schema constraints, CloudKit-backed SwiftData models.** These apply to every `@Model` in
every feature's `_data` package, and need to be designed in from the start rather than
discovered mid-migration:

- Every stored attribute must either be optional or have a default value — CloudKit has no
  concept of a required field with no fallback.
- No `@Attribute(.unique)` — CloudKit has no unique-constraint equivalent, so SwiftData
  can't enforce one on a synced model.
- Relationships must be optional, and to-many relationships need an inverse.

These constraints apply uniformly, so there's no per-feature exception to design around.

**Same-day duplicates are merged on read.** Without `.unique`, two devices can each create
a record for the same natural key (a `DailyMetricRecord` day, stored as a `yyyy-MM-dd`
string so it can't drift across time zones) before either has synced. On read, the store
merges them (per field, the non-nil value from the most recently modified record, by a
`modifiedAt` attribute), saves the survivor and deletes the extras. A field cleared on one
device can come back from an older duplicate this way; accepted, since it needs two
devices writing the same day before a sync.

**Conflict resolution is plain last-writer-wins, everywhere.**
CloudKit resolves concurrent record writes at the record level with LWW; Steady doesn't
layer any custom merge logic on top (collapsing duplicate *records*, above, is the only
merge). Coach transcripts never reach CloudKit (they stay on the iPhone, §11), so merging
append-style data across devices never comes up.

**iCloud is optional: a banner, not a gate.** Steady never blocks on the iCloud account
status. Signed out (or iCloud restricted or temporarily unavailable), the app works normally
and SwiftData keeps the data on the device; CloudKit mirroring just doesn't sync. Once the
user signs in, `NSPersistentCloudKitContainer` uploads what was saved locally. The Today screen
shows a dismissible `ICloudSyncBanner` (`account_presentation`) saying the data stays on this
device and won't sync, with "Open Settings"; the status is re-checked on every return to the
foreground, so the banner goes away after sign-in. There is no sign-in screen or redirect.
Why: App Review guideline 5.1.1(v) pushes back on gating core features behind sign-in, and a
reviewer device that isn't signed into iCloud would otherwise see only a sign-in screen. This
replaces the earlier hard requirement (no local-only fallback); it adds no session or auth
code, because "local-only" is just SwiftData without sync. Decision record:
`docs/technical_decisions.md`, "iCloud is optional: a banner, not a gate".

**Multiple users = one copy per person.** Friends install via TestFlight, each with their own
iCloud private database; nothing in this section changes per user. Since other people's data is
now involved, the account-loss mitigation is a user-triggered data export (CSV/JSON) rather
than any backend copy: Settings → Export (`features/data_export`), handed to the system share
sheet. It covers daily metrics and check-in statuses, and on the iPhone each coach session's
date, kind and summary, not the full transcript (decided 2026-10-24; JSON only, as
`coachSessions`, read through `CoachRepository`; the CSV stays one row per day). A summary may
mention Health numbers the coach discussed. The summary prompt asks for tracking habits and
next week's plan, leaving out cravings and exact numbers (cravings aren't exported), but a
model can't be held to that every time, so the docs don't promise it. That's accepted, and it isn't a 5.1.3 exception:
the guideline bars storing health information in iCloud, and the invariant it protects —
Health values are never written to the synced store or Steady's CloudKit container — still
holds. An export is a local file the user chooses to share, so those numbers leave the phone
only by their own hand. The JSON's `schemaVersion` (2) marks the change; 3 adds
`savedFoods` on the iPhone (#237: each saved food's name, amount, kcal, macros, `estimated`
and `savedAt`, never its id; the key is absent where saved foods aren't bound), and a failed
read of them fails the export like the daily rows; 4 adds `meals` on the iPhone (My meals, #371: each
meal's name, `savedAt` and items with name, amount, kcal, macros and `estimated`, never ids; absent where
food logging isn't bound, and a failed read fails the export too). The CSV doesn't change. An export is never
partial: a failed read of the daily rows fails it, and no file is shared. **The one exception
is coach history** (decided 2026-10-25): if `coach_sessions.json` can't be read, the export
still goes ahead with every daily row, the JSON's `coachSessions` is `null` (distinct from `[]`,
no sessions, and from the key being absent, no coach on this device), and the screen says
so. For a corrupt file it says "Your conversations with Charles couldn't be read, so they were
left out. You can delete them in Settings → Charles." For a file-system error, which may not recur,
it says "...couldn't be read just now, so they were left out. Export again to include them." The CSV
is unaffected. Data the user hasn't exported is still lost with the Apple ID, because
CloudKit's private database has no separate backup.

**Cravings are device-only, by design.** Craving check-ins (`features/cravings`) are the
one data type that is *not* SwiftData/CloudKit: `cravings_data` keeps them in a JSON file in
the iPhone's app support directory, never synced. They read as health data, and App Store
5.1.3(ii) says apps may not store personal health information in iCloud. Don't move them into
the synced store. The coach reads them on the iPhone (§11); the Mac never sees them. The
file is deliberately **left in the user's own iOS device backup** (iCloud Backup, if they use
it), so a restored phone keeps its history; the Settings text and PRIVACY.md say so plainly.
Decision record: `docs/technical_decisions.md`, "Craving support: iPhone, guided, device-only".
"Device-only" is about storage: a coach session also sends the week's craving check-ins to
Anthropic for the reply, with consent (above).

**The early coach user flag is device-only too** (#188). `FileEarlyCoachUserRepository`
(`subscription_data`) keeps `early_coach_offer.json` (`{"version": 1, "usedCoach": bool}`) next
to `coach_consent.json`: decided once, on the first launch of a build with it, from whether
`coach_sessions.json` holds any session that started before this launch
(`app/lib/early_coach_offer.dart`, awaited before the first frame for up to a second; a check
that finishes later never counts a session made since launch), and never changed. It's what lets the paywall offer two weeks free to people who
used 1.0's free coach. Never synced; in the person's own device backup.

**The weekly promise is device-only too** (#398). `FilePromiseRepository` (`checkin_data`) keeps
`promises.json` (`{"version": 1, "promises": [{"week": "yyyy-MM-dd", "text"}]}`, one promise of at
most 80 characters per Friday–Thursday week) next to `reminder.json`: never SwiftData/CloudKit, never
synced, in the person's own device backup. Missing or unreadable reads as none. The daily check-in
answers it with the same three statuses (Kept it = `logged`, Partly = `partial`, Not today =
`skipped`), so the shared store is unchanged. With no promise the check-in asks "How did today go?"
(Went well / Partly / Not today; only the first answer differs), never about logging. A week is worded
by whether it had a promise
(`weekPromiseProvider(weekStart)`, `weekHeadline`, `checkInLabel`): a new place that names a status or
counts days takes `promised` too. Never sent to the coach; in the JSON export (`promises`,
`schemaVersion` 5). Bound on iOS only (`promiseSupportAvailableProvider`). Decision record:
`docs/technical_decisions.md`, "One promise a week is what the check-in answers". Saving one records
`promise_saved` (`how`: made, kept, fresh or edited; never the words). The coach's screens say
"check-ins", not "logging" (#407), but `formatCoachWeek`'s words ("logged fully") are the ones the
proxy's instructions name: change both together.

**The coach consent answer is device-only too.** `FileCoachConsentRepository`
(`coach_data`) keeps `coach_consent.json` (`{"version": n}`, the consent text's version the
person agreed to) next to `coach_sessions.json`: never SwiftData/CloudKit, never synced, in
the person's own device backup like the sessions. Missing or corrupt reads as not given.

**The food estimate consent answer is device-only too** (#203).
`FileFoodEstimateConsentRepository` (`food_log_data`) keeps `food_estimate_consent.json`
(`{"version": n}`, the version of `FoodEstimateConsent` the person agreed to) next to
`coach_consent.json`: a separate answer from the coach's, never SwiftData/CloudKit, never
synced, in the person's own device backup. Missing or corrupt reads as not given. Bound on iOS
only; `foodEstimateConsentGivenProvider` is `true` only for the current version, so bumping
`FoodEstimateConsent.currentVersion` asks everyone again. Withdrawing reads as "no" from its
first line, before the file is deleted, and the estimator checks it before every estimate and
again right before its request.

**Groups are the exception: names and stones are kept on Steady's server** (decided 2026-12-23,
`docs/technical_decisions.md`, three "Groups" sections), for people who agree and join one. On the
phone: `FileGroupsConsentRepository` (`groups_data`) keeps `groups_consent.json` (`{"version": n}`) next
to `coach_consent.json`, a separate answer, device-only like it; missing or corrupt reads as not given.
The member's random ID and secret are one synchronizable Keychain item (§8), never a file,
`UserDefaults` or CloudKit: iCloud Keychain carries it to the person's other iPhones when it's on, and it
survives deleting the app. A Keychain error is a failure, never "no member", which would make a second
one. The invite codes of groups they run are a second item like it (#410); deleting the member forgets
them first, and turning a code off, removing someone, leaving or losing the group forgets that group's (#412).
`stickers.json` (`FileUnlockedStickersStore`, #474) is the IDs of the stickers they've unlocked and which are
still to be shown: device-only like it, kept when they leave a group and deleted with their group data.
`groups_week.json` (`FileGroupsWeekNotesStore`, #411) is what this iPhone remembers about their
groups' weeks: who they waved at, when and with which line, and which waves were
noticed and opened. Random IDs, days and line IDs only, never a name or a stone; device-only like the consent, in the
person's own device backup, and cleared once they're in no group or delete their group data. Health values, food, cravings, coach chats and the promise's words never go to a group, and a
skipped day is never sent.
`FileWaveNotificationSettingsRepository` keeps `wave_notifications.json` (`{"version": 1, "on",
"sentToken"?}`, #414) next to the consent, device-only too: the switch (missing reads as on, unreadable as
off) and the push token the server may have, kept so it can be taken off after a failure.

**Onboarding is device-only too.** `FileOnboardingRepository` (`onboarding_data`) keeps
`onboarding.json` (whether onboarding is done, the screen to resume from, and the About me
answers) next to `coach_consent.json`. Like the consent file, it's never SwiftData/CloudKit
and never synced, and it's in the person's own device backup. It's bound on iOS only.
Missing reads as not completed. Unreadable counts as done, and the next write replaces it.
Screen 3's answer (where the person heard about Steady) is never stored: it's only the
`onboarding_source` event.

**The check-in reminder is device-only too** (#211). `FileReminderSettingsRepository`
(`reminder_data`) keeps `reminder.json` (`{"version": 1, "enabled", "hour", "minute", "askAgainOn"?}`; the last is the day of onboarding's
check-in, asked about that evening anyway) next to `onboarding.json`; missing or unreadable reads as off. An answer given on the notification
waits in the app's `UserDefaults` (native side, `CheckInReminderChannel.swift`) until
`ReminderSync` saves it as that day's check-in through the shared store, so it syncs like any
other check-in from then on. Nothing is ever written as "skipped" on its own: a day nobody
answers stays empty. Decision record: `docs/technical_decisions.md`, "A check-in reminder you
answer from the lock screen". **The file existing means the person has answered** (`answered()`, #396):
with none, Today shows `ReminderOfferCard` under the week card (`TodayScreen`, `reminderOfferShows`) and
the promise editor offers the switch; any answer, a "no" from iOS included, is stored and ends both.
Each answer is a `checkin_reminder_answered` usage event (`on`, `from`), recorded by the controller.

**The workout reminders' settings are device-only too** (#295).
`FileWorkoutReminderSettingsRepository` (`workout_reminder_data`) keeps `workout_reminders.json`
(`{"version": 1, "morning": {"enabled", "hour", "minute"}, "evening": {...}}`; both off, 8:00 AM and
7:30 PM, until the person turns one on) next to `reminder.json`: never SwiftData/CloudKit, never
synced, in the person's own device backup. Missing or corrupt contents read as both off; a file-system read error is a storage failure (the sync keeps the schedule it has). A lock-screen
"Yes, I did" waits in the app's `UserDefaults` (native side, `WorkoutReminderChannel.swift`, key
`steady.workoutReminder.pendingAnswers`) until `WorkoutReminderSync` saves it as a "yes" through the
workout week's controller (`workouts.json`), then clears it. "Not today" is never kept.

**Meals waiting for their estimate are device-only too** (#200, #231).
`FilePendingEstimateRepository` (`food_log_data`) keeps `pending_estimates.json`
(`{"version": 1, "pending": [...]}`: each meal's id, time, kind (photo or described), locale,
text if any, state (`estimating` or `ready`) and the estimate once it's back) next to
`onboarding.json`: never SwiftData/CloudKit, never synced, in the person's own device backup.
Never a photo: that waits in the caches directory (#230), below. A meal leaves the file when it's
reviewed, discarded or 24 hours old. Missing or unreadable reads as empty, and the next write
replaces it. What's saved on review goes to Apple Health only (§1), never to a Steady file.
A meal's id (a random UUID) is also its estimate's `requestId`: build the request with
`PendingEstimate.estimateRequest`, so every retry of it, after a relaunch too, carries the same
id and the proxy counts it once against the day's limit. Two small things wait in the app's
`UserDefaults` (native side, `FoodEstimateChannel.swift`): whether Steady has asked to notify
(`steady.foodEstimate.askedNotifications`) and the meal ids of tapped notifications not yet
opened (`steady.foodEstimate.openedMeals`); never what was eaten. A notification shows only
the meal word and its items and calories, on the phone, from the phone.

**A meal's photo waits in caches, never backed up** (#230). `FileFoodPhotoStore`
(`food_log_data`) keeps the shrunk JPEG (no EXIF, no GPS) as `food_photos/<mealId>.jpg` in the
caches directory (`foodPhotosDirectory`), marked excluded from backup, written to a
`.partial` file first. It's deleted when the estimate comes back (or is refused, or the
request was bad), when the meal is discarded or reviewed, and by a sweep at every launch and
resume of any photo whose meal isn't waiting or that's a day old. The system may clear caches
sooner; a meal whose photo is gone says so, with Add by hand and Discard. Never synced, never in
a backup, never in the photo library. It leaves the phone only inside its estimate's request
(base64, §5, "Logging food"), and the proxy neither stores nor logs it. Whether Steady has
shown iOS's camera sheet waits in `UserDefaults` (`steady.foodPhoto.askedCamera`,
`FoodPhotoChannel.swift`).

**Saved foods are device-only too** (#237). `FileSavedFoodRepository` (`food_log_data`) keeps
`saved_foods.json` (`{"version": 1, "foods": [...]}`: each food's id, name, amount, kcal,
macros, `estimated` and `savedAt`) next to `onboarding.json`: never SwiftData/CloudKit, never
synced, in the person's own device backup. Missing or unreadable reads as empty, and the next
write replaces it. Names are unique (saving one again updates it). Recents are never stored:
they're read from Health each time. Settings → Saved foods → Delete removes the file.

**Meals are device-only too** (My meals, #367). `FileMealRepository` (`food_log_data`) keeps
`meals.json` (`{"version": 1, "meals": [{id, name, savedAt, items: [{name, amount?, kcal, proteinG?,
carbsG?, fatG?, estimated}]}]}`) next to `saved_foods.json`: never SwiftData/CloudKit, never synced,
in the person's own device backup. A meal is a name (unique, at most 60) and 1 to 20 items, each a
food a saved food could be (a name, 1 to 5,000 kcal); its totals are always worked out from the
items (`Meal.total`), "about" when any item is an estimate. Missing or unreadable reads as empty.
**Logging a meal** (`QuickLogController.logMeal`, one tap at a `FoodPortion` that scales every item)
writes each item to Health like a saved food, with `SteadyMealName` (the name then, a copy) and
`SteadyMealTemplateId` (the meal's id) on every sample; renaming or deleting the meal never changes
past entries, and Health stays the log: Steady keeps only the definition. Both keys are checked
(`validateMealLabel`, 1 to 60 characters), stay inside Health and are absent on food that isn't
from a meal. **Usage events (#371):** `meal_saved` (`items`, `from`: createMeal or edit; recorded by the router's
`onSaved`) and `meal_logged` (`items`, `portion`: half, one, oneAndHalf or two; `from`: chip or list; recorded by
`QuickLogController.logMeal` and `logRecentMeal`, next to `food_logged`), in `AnalyticsEvent` and PRIVACY.md; never a
name or a number. No new App Privacy answer (`docs/testflight.md` §6, checked 2026-12-21). **Create a meal (#368):** the + sheet's "Create a meal" link opens `CreateMealRoute` (`/food/meals/new`) and
`EditMealRoute` (`/food/meals/:mealId`), both under `HomeRoute` on the root navigator, redirecting home where food
logging isn't bound. They show food_log's `CreateMealModule` (name, totals worked out from the items, Save, and
Delete with a confirm when editing; callbacks `onBack`, `onSaved`, `onDeleted`) and its `MealItemPicker` (saved
and recent foods, Search all foods through the free Open Food Facts search, Add by hand); `Meals`
(`mealsProvider`) saves and deletes through `MealRepository`. Nothing is written to Health, and editing a saved
food never changes a meal.
**Meals in the + sheet and See all (#369):** the chips row leads with saved meals (a stack icon, name,
calories), then recent meals whose definition was deleted (`recentMealsOf`, from Health entries sharing a
`SteadyMealTemplateId`, logged again as a one-off by `QuickLogController.logRecentMeal`), then foods. A meal's
entries never fill the recent foods (`recentFoodsOf` skips them). The row's "Edit" became **See all**: it opens
`SavedFoodsRoute`, now "Saved foods and meals": Charles and "What's on the menu?", a search (on the phone),
All | My meals | Foods, a + on each row at the amount pill's portion (the router shows the undo banner and the
screen stays open), a pencil on each row (a meal opens `EditMealRoute`) and "Create a meal" pinned at the
bottom. Today's food card titles a meal logged from a saved meal with its name (`SteadyMealName`) and total,
its item names, time and "meal" underneath; the item rows stay below it so each can still be edited.
Settings' card is "Saved foods and meals" (both counts; Delete removes both stores, never Health).

**The workout plan is device-only too** (#297). The plan (up to 5 items:
name, times a week, optional days), the links from Apple Health workout types to plan items and
the "yes" answers for planned workouts Health didn't record are kept in `workouts.json` ("The
workout week is device-only too", below): never SwiftData/CloudKit, never synced, in the person's
own device backup. They read as health data, like cravings (5.1.3(ii)). Apple Health keeps its own
copy of its workouts. A "yes" is never written to Apple Health. The workouts themselves are
read live from Health and never stored (§1). Raw workouts, the plan, links and answers are never
sent to the proxy, Anthropic or Steady's CloudKit store. Only these usage events leave, with counts,
yes/nos and fixed labels: `workout_plan_saved` (`items`, `from`), `workout_answered` (`yes`),
`workout_reminders_changed` (`morning`, `evening`) and `workout_logged` (`from`, `source`, `minutes`
yes/no; #343: never the name, minutes or day, no calorie field), in `AnalyticsEvent` (built). Workouts
logged by hand (#341) are kept in the same `workouts.json` as `logged`, device-only like the plan, never
written to Apple Health and not in the JSON export. Decided 2026-12-14: Fitness is declared for
Analytics (not linked, not tracking) in the App Privacy answers; Jordan entered it in App Store
Connect on 2026-12-19 (`docs/testflight.md` §6). Decision record:
`docs/technical_decisions.md`, "A workout week".

**Which notifications were seen is device-only too** (#480). `FileNotificationsSeenStore`
(`app/lib/notifications.dart`) keeps `notifications_seen.json` (`{"version": 1, "seen": [id]}`, the last
200) next to `announcements.json`: ids made of random IDs and days, never a name or a number. Missing or
unreadable reads as nothing seen. The notifications themselves are never stored.

**When Steady asked for a review is device-only too.** `FileReviewAskedStore` (`app/lib/review_prompt.dart`)
keeps `review_prompt.json` (`{"version": 1, "askedAt": [3, 30]}`: how many stones there were at each ask)
next to `announcements.json`. Unreadable, or a failed write, asks nothing. `ReviewPrompt.stoneSaved` shows
Apple's own prompt (`steady/review`, `ReviewChannel.swift`) after a check-in on Today: at 3 stones ever
("Not today" counts as one), once more 27 later, then never. Not after "Not today", not over an announcement, a new sticker
or another screen, and not on a test build. Never put a question of our own in front of it (App Review
5.6.1), and never call it from a button: Settings → Rate Steady (`RateSteadyCard`) opens the App Store
instead. Decision record: `docs/technical_decisions.md`, "Asking for a review, after three stones".

**Which announcements were seen is device-only too.** `FileAnnouncementRepository`
(`announcements_data`) keeps `announcements.json` (`{"version": 1, "seen": [id]}`) next to
`onboarding.json`; missing or unreadable reads as nothing seen.

**The workout week is device-only too** (#291). `FileWorkoutsRepository` (`workouts_data`)
keeps `workouts.json` (`{"version": 1, "plan": {"items": [...]}, "links": {type: itemId|null},
"answers": [{date, planItemId, answeredAt}]}`) next to `onboarding.json`: never
SwiftData/CloudKit (5.1.3(ii)), never synced, in the person's own device backup, and never
written to Apple Health. A link is a Health workout type code to a plan item, or `null` for
"not in the plan"; a type with no entry is unlinked and asked once. Missing or unreadable (any
part of it) reads as no plan, and the next write replaces it. The recorded workouts themselves
are never stored: they're read live from Health (§1). Removing a plan item unlinks its types
and drops its answers. `workoutWeek` (`workouts_domain`) is the pure Friday–Thursday view.

**Sharing is share cards, not live data.** A rendered image handed to the system share sheet
(`share_plus`), built inside the owning feature's `_presentation` package. The card reads
existing check-in and metric data through those features' domain repositories (§2, §9); no new
schema, persistence layer, or CloudKit change is needed. Decision record:
`docs/technical_decisions.md`, "Sharing is share cards, not live data".

**The one thing that would change this:** a feature where one user's data appears inside
another user's app. That needs CloudKit's shared database, which **SwiftData doesn't support**
— so it means Core Data (`NSPersistentCloudKitContainer`) or a hand-written CloudKit sync layer.
Read `docs/live_sharing_research.md` before designing any such feature.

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
  commit. Don't pass `--delete-conflicting-outputs`: current `build_runner` ignores it
  with a warning, since deleting stale outputs is now the default.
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
- No `get_it`. It was removed in migration step 5 (W5, PR #22), along with
  `app/lib/bootstrap.dart`; the invariant test kept its name,
  `app/test/bootstrap_test.dart`. Don't reintroduce either.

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
