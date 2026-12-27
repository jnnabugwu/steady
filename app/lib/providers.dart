/// Dependency injection for the whole app (CLAUDE.md §9, D1 Option A).
///
/// Each `*_presentation` package declares the repository providers it needs,
/// typed against its domain interface, and throws unless overridden. This
/// file is the one place that binds them to their `*_data` implementations,
/// via [appProviderOverrides]. `main.dart` passes that list to
/// `ProviderScope`, and `test/bootstrap_test.dart` builds a container from
/// the same list, so the tests exercise the real wiring.
///
/// One app, two platform targets, so there's one override list, not one per
/// target. When an implementation does differ by platform (e.g. the
/// HealthKit datasource), the choice is made inside this file with
/// `Platform.isIOS`/`isMacOS` or conditional imports. The shared store is
/// SwiftData on both targets (in-memory in tests, see [dailyMetricStore]),
/// every other repository is in-memory, the same on both platforms, and
/// the account status goes through the `steady/account` platform channel,
/// whose one Dart implementation talks to a per-platform Swift handler
/// (`app/macos/Runner/MainFlutterWindow.swift`,
/// `app/ios/Runner/AppDelegate.swift`).
///
/// **Shared-store invariant:** [dailyMetricRepositoryProvider] is the single
/// `DailyMetricRepository`. Every override that needs it does
/// `ref.watch(dailyMetricRepositoryProvider)` and never constructs its own.
/// If that's ever broken, checkin/metrics/pdf_import each end up with a
/// private copy of the store, and their writes silently stop being visible
/// to each other (or to data_export, which would then export an empty or
/// stale copy) even though every isolated unit test still passes.
/// `test/bootstrap_test.dart` guards this against [appProviderOverrides].
///
/// **Apple Health is iOS only, and never stored** (#74, #75): the iPhone
/// reads Health live and keeps the values in memory while they're shown;
/// they're never written to the shared store, which is mirrored to iCloud
/// (App Store guideline 5.1.3(ii)). The Mac and the coach have no Health
/// data. [healthKitRepositoryProvider] is bound only when
/// [appProviderOverridesFor] is built with `isIOS: true`; everywhere else it
/// stays `null`, and Health reads (`metricsHealthKitRepositoryProvider`,
/// `health_access.dart`) return nothing.
///
/// **Craving support is iOS only, and device-only** (#109): the iPhone
/// stores craving check-ins in a JSON file in its application support
/// directory ([cravingStoreFile]), never in SwiftData/CloudKit, so they
/// never reach iCloud (App Store 5.1.3(ii); CLAUDE.md §7). Like Apple
/// Health, it's bound only when [appProviderOverridesFor] is built with
/// `isIOS: true`, which also sets `cravingSupportAvailableProvider`; on
/// macOS the repository stays unbound and every craving surface renders
/// nothing.
///
/// **The coach is iOS only, and its sessions are device-only** (#78,
/// CLAUDE.md §11): transcripts and summaries are kept in a JSON file in the
/// application support directory ([coachStoreFile]), never in
/// SwiftData/CloudKit, for the same 5.1.3(ii) reason as cravings.
/// `coachRepositoryProvider`, `coachSupportAvailableProvider` and the
/// export's `exportCoachRepositoryProvider` are bound only when
/// [appProviderOverridesFor] is built with `isIOS: true`; the Mac binds no
/// coach provider at all.
///
/// **The coach is iOS only** (#151, CLAUDE.md §11): its model
/// (`coachModelProvider`, `HostedCoachModel`: Claude behind Steady's proxy,
/// `jnnabugwu/steady-backend`, over HTTPS with App Attest) is bound only
/// when [appProviderOverridesFor] is built with `isIOS: true`. On macOS it
/// stays unbound, and there's no coach code in `app/macos/` at all. Its
/// transport is [steadyProxyClientProvider] (`steady_proxy`, App Attest and
/// the subscription), shared with every proxy caller and bound in the same
/// iOS-only block. The proxy's URL comes from
/// `--dart-define=COACH_PROXY_URL` (`SteadyProxyConfig.fromEnvironment`);
/// without it the coach says it's off. **Nothing is sent without
/// consent** (#153): the model reads `coachConsentGivenProvider` before
/// every request, and that answer comes
/// from `coachConsentRepositoryProvider`, bound in the same iOS-only block
/// to `coach_consent.json` ([coachConsentFile]), device-only like the
/// sessions. Anywhere it isn't bound, consent reads as not given.
/// The coach's context providers (#80: check-ins, calories eaten, Health,
/// cravings) are bound in the same iOS-only block, each to the owning
/// feature's own repository, never a second instance.
///
/// **Onboarding is iOS only, and device-only** (#161,
/// docs/design/onboarding.md): whether it's done, the screen to resume
/// from and the About me answers are kept in `onboarding.json`
/// ([onboardingFile]), next to `coach_consent.json`, never in
/// SwiftData/CloudKit. `onboardingRepositoryProvider` and
/// [onboardingSupportAvailableProvider] are bound only when
/// [appProviderOverridesFor] is built with `isIOS: true`; anywhere else
/// (the parked Mac, and tests that don't opt in) onboarding never shows,
/// because [onboardingSupportAvailableProvider] says so before the
/// unbound repository is ever read (`onboarding.dart`).
///
/// **The coach's subscription is iOS only** (#181,
/// docs/technical_decisions.md, "The coach is paid"):
/// `subscriptionRepositoryProvider` and `subscriptionSupportAvailableProvider`
/// are bound only when [appProviderOverridesFor] is built with
/// `isIOS: true`, to `RevenueCatSubscriptionRepository` (RevenueCat's
/// `purchases_flutter`, StoreKit 2) with the key from
/// `--dart-define=REVENUECAT_API_KEY` (`RevenueCatConfig.fromEnvironment`).
/// Without a usable key every call is `SubscriptionNotConfiguredFailure`
/// and the SDK is never touched, so tests built from this list need no
/// plugin. Nothing about the subscription is stored by Steady.
///
/// **Food logging is iOS only** (#200, docs/technical_decisions.md,
/// "Steady is the food log"): `foodLogSupportAvailableProvider`, the food
/// log (`HealthFoodLogRepository`, over [healthKitRepositoryProvider]: Apple
/// Health is the log, Steady keeps no copy), the estimator
/// (`HostedFoodEstimator`, over [steadyProxyClientProvider]) and the meals
/// waiting for their estimate (`pending_estimates.json`,
/// [pendingEstimatesFile], device-only like cravings) are bound only when
/// [appProviderOverridesFor] is built with `isIOS: true`. **Nothing is
/// sent for an estimate without consent** (#203): the estimator reads
/// `foodEstimateConsentGivenProvider` before every estimate and again right
/// before its request, and that answer comes from
/// `foodEstimateConsentRepositoryProvider`, bound in the same iOS-only
/// block to `food_estimate_consent.json` ([foodEstimateConsentFile]),
/// device-only next to `coach_consent.json`. Anywhere it isn't bound,
/// consent reads as not given. Saved foods (#237) are bound in the same
/// block to `saved_foods.json` ([savedFoodsFile]), device-only too, and
/// the export reads them through that one instance.
/// Estimates run in the background (#231): their request under an iOS
/// background task (`foodBackgroundWorkProvider`), and the notification
/// that says one is ready while Steady isn't on screen
/// (`foodEstimateNotificationsProvider`), both on the
/// `steady/food_estimates` channel, bound in the same iOS-only block.
/// Unbound, a request runs as is and nothing is posted.
/// A meal can be photographed (#230): `foodPhotoSourceProvider` (camera
/// permission and the system photo picker, `steady/food_photo`,
/// `app/ios/Runner/FoodPhotoChannel.swift`), `foodPhotoShrinkerProvider`,
/// `foodPhotoStoreProvider` (caches, [foodPhotosDirectory]) and
/// `foodCameraFactoryProvider` (the `camera` plugin), bound in the same
/// iOS-only block. Unbound, there's no "Snap a photo".
///
/// **Speech-to-text is iOS only, and on device** (#201,
/// docs/technical_decisions.md, "Voice food logging writes to Apple
/// Health, and is paid", item 4): [speechRecognizerProvider] is bound only
/// when [appProviderOverridesFor] is built with `isIOS: true`, to the
/// `steady/speech` channel (`app/ios/Runner/SpeechChannel.swift`), which
/// recognizes on the iPhone only and never stores or sends the audio.
/// Everywhere else it's `null`, and the mic isn't shown.
///
/// **Usage sharing** (`usage_sharing.dart`):
/// `analyticsProvider`, which features record their events through, is
/// bound to [postHogAnalyticsProvider], `null` (so nothing is sent) unless
/// `main.dart` built one: a key, iOS, and a known install source. Tests built
/// from this list send nothing.
library;

import 'dart:io';
import 'dart:ui' show Brightness;

import 'package:account_data/account_data.dart';
import 'package:account_presentation/account_presentation.dart';
import 'package:analytics/analytics.dart';
import 'package:announcements_data/announcements_data.dart';
import 'package:announcements_presentation/announcements_presentation.dart';
import 'package:checkin_data/checkin_data.dart';
import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:coach_data/coach_data.dart';
import 'package:coach_presentation/coach_presentation.dart';
import 'package:cravings_data/cravings_data.dart';
import 'package:cravings_presentation/cravings_presentation.dart';
import 'package:daily_metrics_data/daily_metrics_data.dart';
import 'package:daily_metrics_domain/daily_metrics_domain.dart';
import 'package:dance_video_data/dance_video_data.dart';
import 'package:dance_video_presentation/dance_video_presentation.dart';
import 'package:data_export_presentation/data_export_presentation.dart';
import 'package:failures/failures.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:food_log_data/food_log_data.dart';
import 'package:food_log_presentation/food_log_presentation.dart';
import 'package:groups_data/groups_data.dart';
import 'package:groups_presentation/groups_presentation.dart';
import 'package:health_sync_data/health_sync_data.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_data/metrics_data.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:onboarding_data/onboarding_data.dart';
import 'package:onboarding_presentation/onboarding_presentation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf_import_data/pdf_import_data.dart';
import 'package:pdf_import_presentation/pdf_import_presentation.dart';
import 'package:reminder_data/reminder_data.dart';
import 'package:reminder_presentation/reminder_presentation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:speech_data/speech_data.dart';
import 'package:speech_domain/speech_domain.dart';
import 'package:steady/announcements.dart';
import 'package:steady/check_in_reminders.dart';
import 'package:steady/groups_sync.dart';
import 'package:steady/notifications.dart';
import 'package:steady/sticker_pasteboard.dart';
import 'package:steady/story_video.dart';
import 'package:steady/usage_sharing.dart';
import 'package:steady_proxy/steady_proxy.dart';
import 'package:subscription_data/subscription_data.dart';
import 'package:subscription_presentation/subscription_presentation.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:workout_reminder_data/workout_reminder_data.dart';
import 'package:workout_reminder_presentation/workout_reminder_presentation.dart';
import 'package:workouts_data/workouts_data.dart';
import 'package:workouts_presentation/workouts_presentation.dart';

part 'providers.g.dart';

/// Which backing store [dailyMetricRepository] uses.
enum DailyMetricStore {
  /// In memory, gone on restart. The default, so tests built from
  /// [appProviderOverrides] touch no disk and need no native plugin.
  inMemory,

  /// SwiftData via the `daily_metrics_store` plugin: the live store on iOS
  /// and macOS. CloudKit sync is gated natively by Info.plist
  /// `SteadyCloudKitEnabled` (CLAUDE.md §7).
  swiftData,
}

/// The store [dailyMetricRepository] is built on. `main.dart` overrides it
/// to [DailyMetricStore.swiftData].
@Riverpod(keepAlive: true)
DailyMetricStore dailyMetricStore(Ref ref) => DailyMetricStore.inMemory;

/// The single shared `DailyMetricRepository` that checkin, metrics and
/// pdf_import all read and write through, and data_export reads from.
/// Backed by [dailyMetricStore].
///
/// The interim JSON file store is no longer used here; `main.dart` migrates
/// its rows into this repository once (`migrateFileStore`).
///
/// `keepAlive`: disposing it would lose the in-memory data and break the
/// shared-store invariant (D6).
@Riverpod(keepAlive: true)
DailyMetricRepository dailyMetricRepository(Ref ref) =>
    switch (ref.watch(dailyMetricStoreProvider)) {
      DailyMetricStore.inMemory => InMemoryDailyMetricRepository(),
      DailyMetricStore.swiftData => SwiftDataDailyMetricRepository(),
    };

/// Apple Health's daily totals, or `null` where Health isn't read: macOS,
/// and tests. `null` by default; [appProviderOverridesFor] binds the
/// `steady/healthkit` channel on iOS only. The one Health source: features
/// that read Health bind their own provider to this one.
///
/// Declared here rather than in a feature package: `health_sync` is
/// headless (no `*_presentation` package).
///
/// `keepAlive`: cheap and stateless (D6).
@Riverpod(keepAlive: true)
HealthKitRepository? healthKitRepository(Ref ref) => null;

/// On-device speech-to-text (#201), or `null` where there's none: macOS,
/// and tests. `null` by default; [appProviderOverridesFor] binds the
/// `steady/speech` channel on iOS only. The one speech source: a feature
/// that takes speech (describing a meal, #202) binds its own provider to
/// this one, as features do with [healthKitRepositoryProvider].
///
/// Declared here rather than in a feature package: `speech` is headless (no
/// `*_presentation` package).
///
/// `keepAlive`: it holds the one session that may be listening.
@Riverpod(keepAlive: true)
SpeechRecognizer? speechRecognizer(Ref ref) => null;

/// The one [GroupsClient] (#409), shared by who the person is
/// (`groupsMemberRepositoryProvider`) and the groups they're in
/// (`groupsRepositoryProvider`). Bound on iOS only.
///
/// `keepAlive`: it owns an HTTP client (D6).
@Riverpod(keepAlive: true)
GroupsClient groupsClient(Ref ref) =>
    throw UnimplementedError('groupsClientProvider is bound on iOS only');

/// App Attest (#150), read only by [steadyProxyClientProvider]. Declared
/// here, like [healthKitRepositoryProvider]: the app layer is where
/// `steady_proxy`'s implementations are chosen, and every proxy caller (the
/// coach, food logging) shares it. [appProviderOverridesFor] binds it on iOS
/// only, to the `steady/app_attest` channel
/// (`app/ios/Runner/AppAttestChannel.swift`); reading it anywhere else
/// throws, as the coach's own providers do on the Mac.
///
/// `keepAlive`: cheap and stateless (D6).
@Riverpod(keepAlive: true)
AppAttest appAttest(Ref ref) =>
    throw UnimplementedError('appAttestProvider is bound on iOS only');

/// The device-only file where the attested App Attest key id is kept
/// between launches: `app_attest_key.json` in the application support
/// directory, next to `coach_sessions.json`. Looked up on first use.
Future<File> appAttestKeyFile() async => File(
  '${(await getApplicationSupportDirectory()).path}/app_attest_key.json',
);

/// Where the attested key id is kept (#150), one per install for every
/// proxy caller. [appProviderOverridesFor] binds it on iOS only, to
/// [appAttestKeyFile]; reading it anywhere else throws.
///
/// `keepAlive`: cheap; the file is the state.
@Riverpod(keepAlive: true)
AppAttestKeyStore appAttestKeyStore(Ref ref) =>
    throw UnimplementedError('appAttestKeyStoreProvider is bound on iOS only');

/// The one [SteadyProxyClient]: signed requests to Steady's proxy
/// (`jnnabugwu/steady-backend`) for every caller (the coach's
/// `HostedCoachModel`, and food logging). One per install, because callers
/// share the App Attest key and the proxy checks its counter: the client
/// lets one request at a time be in flight, whoever made it.
/// [appProviderOverridesFor] binds it on iOS only; reading it anywhere else
/// throws.
///
/// `keepAlive`: it holds the HTTP client and the request in flight; it's
/// closed when the container is.
@Riverpod(keepAlive: true)
SteadyProxyClient steadyProxyClient(Ref ref) =>
    throw UnimplementedError('steadyProxyClientProvider is bound on iOS only');

/// Whether this device has onboarding: `false` by default, so the parked
/// Mac and tests that don't opt in never show it and never read
/// `onboardingRepositoryProvider` (which throws unless bound).
/// [appProviderOverridesFor] sets it on iOS only, with the repository.
///
/// Declared here rather than in `onboarding_presentation`: whether and
/// when the flow shows is the app's decision (`onboarding.dart`).
///
/// `keepAlive`: a constant for the app's lifetime.
@Riverpod(keepAlive: true)
bool onboardingSupportAvailable(Ref ref) => false;

/// Whether the app shows its light or dark colors (#488). Dark for everyone
/// until #489 adds the switch and the change at 6 PM. To look at light on a
/// debug build, run with `--dart-define=STEADY_LIGHT=true`.
///
/// `keepAlive`: app-scoped, read by the app root.
@Riverpod(keepAlive: true)
Brightness appBrightness(Ref ref) =>
    kDebugMode && const bool.fromEnvironment('STEADY_LIGHT')
    ? Brightness.light
    : Brightness.dark;

/// Opens an external link in the browser. Returns whether it opened.
typedef AppLinkOpener = Future<bool> Function(Uri uri);

/// How app-level screens open an external link (Settings' privacy policy).
/// Defaults to the system browser through `url_launcher`; tests override
/// it so they never reach the plugin.
///
/// `keepAlive`: cheap and stateless (D6).
@Riverpod(keepAlive: true)
AppLinkOpener appLinkOpener(Ref ref) =>
    (uri) => launchUrl(uri, mode: LaunchMode.externalApplication);

/// Binds every feature-declared repository provider to its `*_data`
/// implementation, for the current platform. Passed to `ProviderScope` in
/// `main.dart`, and used as-is by `test/bootstrap_test.dart`.
final List<Override> appProviderOverrides = appProviderOverridesFor(
  isIOS: Platform.isIOS,
);

/// The device-only craving file: `cravings.json` in the application
/// support directory. Looked up on first use, not at launch.
Future<File> cravingStoreFile() async =>
    File('${(await getApplicationSupportDirectory()).path}/cravings.json');

/// The device-only coach file: `coach_sessions.json` in the application
/// support directory. Looked up on first use, not at launch.
Future<File> coachStoreFile() async => File(
  '${(await getApplicationSupportDirectory()).path}/coach_sessions.json',
);

/// The device-only coach consent file: `coach_consent.json` in the
/// application support directory, next to `coach_sessions.json`. Holds only
/// the version of the consent text the person agreed to. Never synced; in
/// the person's own device backup like the sessions. Looked up on first use.
Future<File> coachConsentFile() async =>
    File('${(await getApplicationSupportDirectory()).path}/coach_consent.json');

/// The device-only file that says whether the person used the coach on
/// Steady 1.0 (#188): `early_coach_offer.json` in the application support
/// directory, next to `coach_consent.json`. Decided once, never synced; in
/// the person's own device backup. Looked up on first use.
Future<File> earlyCoachOfferFile() async => File(
  '${(await getApplicationSupportDirectory()).path}/early_coach_offer.json',
);

/// The device-only onboarding file: `onboarding.json` in the application
/// support directory, next to `coach_consent.json`. Whether onboarding is
/// done, the screen to resume from and the About me answers. Never synced;
/// in the person's own device backup. Looked up on first use.
Future<File> onboardingFile() async =>
    File('${(await getApplicationSupportDirectory()).path}/onboarding.json');

/// The device-only check-in reminder setting (#211): `reminder.json` in the
/// application support directory, next to `onboarding.json`. On or off,
/// and the time. Never synced. Looked up on first use.
Future<File> reminderFile() async =>
    File('${(await getApplicationSupportDirectory()).path}/reminder.json');

/// The device-only weekly promises (#398): `promises.json` in the
/// application support directory, next to `reminder.json`. Never synced.
Future<File> promisesFile() async =>
    File('${(await getApplicationSupportDirectory()).path}/promises.json');

/// The device-only workout week (#291): `workouts.json` in the application
/// support directory, next to `onboarding.json`. The plan, the links from
/// Apple Health's workout types and the person's "yes" answers. Kept out of
/// Steady's CloudKit and synced storage (never SwiftData), but part of the
/// person's own iCloud Backup, like cravings. Never written to Apple Health.
/// Looked up on first use.
Future<File> workoutsFile() async =>
    File('${(await getApplicationSupportDirectory()).path}/workouts.json');

/// The device-only workout reminders' settings (#295):
/// `workout_reminders.json` in the application support directory, next to
/// `reminder.json`. Each reminder on or off, and its time. Never synced.
/// Looked up on first use.
Future<File> workoutRemindersFile() async => File(
  '${(await getApplicationSupportDirectory()).path}/workout_reminders.json',
);

/// The device-only record of which announcements were seen:
/// `announcements.json` in the application support directory, next to
/// `onboarding.json`. Never synced. Looked up on first use.
Future<File> announcementsFile() async =>
    File('${(await getApplicationSupportDirectory()).path}/announcements.json');

/// The device-only food-estimate consent file (#203):
/// `food_estimate_consent.json` in the application support directory, next
/// to `coach_consent.json`. Holds only the version of the consent text the
/// person agreed to. Never synced; in the person's own device backup.
/// Looked up on first use.
Future<File> foodEstimateConsentFile() async {
  final support = await getApplicationSupportDirectory();
  return File('${support.path}/food_estimate_consent.json');
}

/// The device-only file of what this iPhone remembers about its groups'
/// weeks (#411): `groups_week.json` in the application support directory.
/// Random IDs and days, never a name or a stone. Looked up on first use.
Future<File> groupsWeekFile() async =>
    File('${(await getApplicationSupportDirectory()).path}/groups_week.json');

/// The stickers someone in a group has unlocked (#474): `stickers.json` next
/// to it. Only the stickers' IDs. Never synced; in the person's own device
/// backup.
Future<File> unlockedStickersFile() async =>
    File('${(await getApplicationSupportDirectory()).path}/stickers.json');

/// The device-only Groups consent file (#409): `groups_consent.json` in the
/// application support directory, next to `coach_consent.json`. Holds only
/// the version of the consent text the person agreed to. Never synced; in
/// the person's own device backup. Looked up on first use.
Future<File> groupsConsentFile() async {
  final support = await getApplicationSupportDirectory();
  return File('${support.path}/groups_consent.json');
}

/// The device-only wave notifications file (#414): `wave_notifications.json`,
/// next to `groups_consent.json`. The switch, and the push token Steady's
/// server may have. Never synced; in the person's own device backup. Looked
/// up on first use.
Future<File> waveNotificationsFile() async {
  final support = await getApplicationSupportDirectory();
  return File('${support.path}/wave_notifications.json');
}

/// The device-only file of meals waiting for their estimate (#200, #231):
/// `pending_estimates.json` in the application support directory, next to
/// `onboarding.json`. A meal's time, kind, text, locale and estimate, never
/// a photo; gone once reviewed, discarded or a day old. Never synced; in
/// the person's own device backup. Looked up on first use.
Future<File> pendingEstimatesFile() async => File(
  '${(await getApplicationSupportDirectory()).path}/pending_estimates.json',
);

/// Where a photographed meal's picture waits for its estimate (#230):
/// `food_photos/` in the caches directory, one `<mealId>.jpg` each, marked
/// excluded from backup. Deleted once the estimate comes back, the meal is
/// discarded or reviewed, or it's a day old; the system may clear caches
/// sooner, and a meal whose photo is gone says so. Never synced, never in
/// a backup. Looked up on first use.
Future<Directory> foodPhotosDirectory() async =>
    Directory('${(await getApplicationCacheDirectory()).path}/food_photos');

/// The device-only file of saved foods (#237): `saved_foods.json` in the
/// application support directory, next to `onboarding.json`. Each food's
/// name, amount, calories and macros, never a photo. Never synced (a list
/// of what someone eats is health information, App Store 5.1.3(ii)); in
/// the person's own device backup. Looked up on first use.
Future<File> savedFoodsFile() async =>
    File('${(await getApplicationSupportDirectory()).path}/saved_foods.json');

/// The device-only file of meals (My meals, #367): `meals.json` in the
/// application support directory, next to `saved_foods.json`. Each meal's
/// name and its foods' names, amounts, calories and macros, never a photo.
/// Never synced (App Store 5.1.3(ii)); in the person's own device backup.
/// Looked up on first use.
Future<File> mealsFile() async =>
    File('${(await getApplicationSupportDirectory()).path}/meals.json');

/// [appProviderOverrides] for a given platform. The platform choices in it
/// are Apple Health, craving support, the coach, its subscription,
/// onboarding, the check-in reminder, food logging, Groups and
/// speech-to-text, all bound
/// only when [isIOS] (see the library comment). A function, not just the
/// list, so tests can build the iOS wiring on any host.
List<Override> appProviderOverridesFor({required bool isIOS}) => [
  if (isIOS) ...[
    healthKitRepositoryProvider.overrideWith(
      (ref) => MethodChannelHealthKitRepository(),
    ),
    // Film with Charles (#328): the permissions and the camera.
    danceCameraPermissionsProvider.overrideWithValue(
      MethodChannelDanceCameraPermissions(),
    ),
    danceCameraFactoryProvider.overrideWithValue(PluginDanceCamera.new),
    danceVideoPickerProvider.overrideWithValue(MethodChannelDanceVideoPicker()),
    danceVideoSaverProvider.overrideWithValue(MethodChannelDanceVideoSaver()),
    danceVideoComposerProvider.overrideWithValue(
      MethodChannelDanceVideoComposer(),
    ),
    // Speech-to-text (#201): on device only, the audio never kept or sent.
    speechRecognizerProvider.overrideWith(
      (ref) => MethodChannelSpeechRecognizer(),
    ),
    // Stickers (#314): a PNG on the pasteboard, local only.
    stickerPasteboardProvider.overrideWithValue(
      MethodChannelStickerPasteboard(),
    ),
    // The Story card's dancing video (#316): encoded on the phone.
    storyVideoEncoderProvider.overrideWithValue(
      MethodChannelStoryVideoEncoder(),
    ),
    cravingSupportAvailableProvider.overrideWithValue(true),
    cravingRepositoryProvider.overrideWith(
      (ref) => FileCravingRepository.locatedBy(cravingStoreFile),
    ),
    coachSupportAvailableProvider.overrideWithValue(true),
    coachRepositoryProvider.overrideWith(
      (ref) => FileCoachRepository.locatedBy(coachStoreFile),
    ),
    // Whether the person agreed to what the coach sends (#153): the version
    // of the consent text, in a device-only file.
    coachConsentRepositoryProvider.overrideWith(
      (ref) => FileCoachConsentRepository.locatedBy(coachConsentFile),
    ),
    // The export reads each session's date, kind and summary through the
    // coach's own repository: the same instance, so the same file.
    exportCoachRepositoryProvider.overrideWith(
      (ref) => ref.watch(coachRepositoryProvider),
    ),
    // Onboarding (#161): shown once, its record in a device-only file.
    onboardingSupportAvailableProvider.overrideWithValue(true),
    onboardingRepositoryProvider.overrideWith(
      (ref) => FileOnboardingRepository.locatedBy(onboardingFile),
    ),
    // The check-in reminder (#211): local notifications, the device-only
    // setting, and the plain check-in repository its sync saves answers
    // through (not the reminding one below, so a save doesn't start
    // another sync). The same shared store either way.
    reminderSupportAvailableProvider.overrideWithValue(true),
    reminderSchedulerProvider.overrideWith(
      (ref) => MethodChannelReminderScheduler(),
    ),
    reminderSettingsRepositoryProvider.overrideWith(
      (ref) => FileReminderSettingsRepository.locatedBy(reminderFile),
    ),
    // The weekly promise (#398): a device-only file. The reminder asks
    // about it, so saving one reschedules, and Today's announcement is for
    // people without one.
    promiseSupportAvailableProvider.overrideWithValue(true),
    promiseRepositoryProvider.overrideWith(
      (ref) => FilePromiseRepository.locatedBy(promisesFile),
    ),
    // The export reads promises through the same instance (#401).
    exportPromiseRepositoryProvider.overrideWith(
      (ref) => ref.watch(promiseRepositoryProvider),
    ),
    reminderPromiseRepositoryProvider.overrideWith(
      (ref) => ref.watch(promiseRepositoryProvider),
    ),
    promisesChangedProvider.overrideWith(
      (ref) => () {
        startReminderSync(
          ref.read(reminderSyncProvider.notifier).syncCheckInReminders(),
        );
        ref.invalidate(announcementCandidatesProvider);
      },
    ),
    reminderCheckInRepositoryProvider.overrideWith(
      (ref) => CheckInRepositoryImpl(ref.watch(dailyMetricRepositoryProvider)),
    ),
    // The workout week (#291): the plan, links and "yes" answers in a
    // device-only file. Workouts themselves are read live from Health.
    workoutsSupportAvailableProvider.overrideWithValue(true),
    workoutsRepositoryProvider.overrideWith(
      (ref) => FileWorkoutsRepository.locatedBy(workoutsFile),
    ),
    // The workout reminders (#295): their own notifications and device-only
    // settings, apart from the check-in reminder. A lock-screen "yes" is
    // saved through the workout week's own controller, so the week updates;
    // Health's workouts are read live and never stored.
    workoutReminderSupportAvailableProvider.overrideWithValue(true),
    workoutReminderSchedulerProvider.overrideWith(
      (ref) => MethodChannelWorkoutReminderScheduler(),
    ),
    workoutReminderSettingsRepositoryProvider.overrideWith(
      (ref) =>
          FileWorkoutReminderSettingsRepository.locatedBy(workoutRemindersFile),
    ),
    workoutReminderReadWorkoutsDataProvider.overrideWith(
      (ref) => ref.watch(workoutsRepositoryProvider).read,
    ),
    workoutReminderReadHealthWorkoutsProvider.overrideWith((ref) {
      final health = ref.watch(healthKitRepositoryProvider);
      return (from, to) async {
        if (health == null) return const <HealthWorkout>[];
        return switch (await health.workoutsBetween(from, to)) {
          Ok(:final value) => value,
          Err() => const <HealthWorkout>[],
        };
      };
    }),
    // Each saved lock-screen "yes" is a `workout_answered` usage event, as
    // a Yes on Today's card is: never which workout, or when.
    workoutReminderSaveYesProvider.overrideWith(
      (ref) => (date, planItemId) async {
        final saved = await ref
            .read(workoutsControllerProvider.notifier)
            .answerYes(date, planItemId);
        switch (saved) {
          case Ok():
            ref
                .read(analyticsProvider)
                .record(AnalyticsEvent.workoutAnswered(yes: true));
            return const Ok(unit);
          case Err(:final failure):
            return Err(failure);
        }
      },
    ),
    reminderAnswersSavedProvider.overrideWith(
      (ref) => (_) {
        refreshAfterReminderAnswers(ref);
        // An answer given on the lock screen is a stone too (#411).
        startGroupsWeekSync(ref.read(groupsWeekSyncProvider.notifier));
      },
    ),
    // The notification center (#480). `main.dart` binds its file.
    notificationsSupportAvailableProvider.overrideWithValue(true),
    // Announcements on Today (`announcements.dart`): the list and its
    // rules, and the device-only seen record.
    announcementCandidatesProvider.overrideWith(steadyAnnouncements),
    announcementRepositoryProvider.overrideWith(
      (ref) => FileAnnouncementRepository.locatedBy(announcementsFile),
    ),
    // The coach's subscription (#181): RevenueCat, anonymous, with the
    // build's key. Configured at launch by main.dart.
    subscriptionSupportAvailableProvider.overrideWithValue(true),
    subscriptionRepositoryProvider.overrideWith(
      (ref) =>
          RevenueCatSubscriptionRepository(RevenueCatConfig.fromEnvironment()),
    ),
    // Two weeks free for 1.0's coach users (#188): the decide-once flag,
    // device-only, and the offer code from the build (never the repo).
    earlyCoachUserRepositoryProvider.overrideWith(
      (ref) => FileEarlyCoachUserRepository.locatedBy(earlyCoachOfferFile),
    ),
    earlyCoachOfferCodeProvider.overrideWithValue(
      const String.fromEnvironment('EARLY_COACH_OFFER_CODE'),
    ),
    // App Attest (#150): the channel, and the device-only key file.
    appAttestProvider.overrideWith((ref) => MethodChannelAppAttest()),
    appAttestKeyStoreProvider.overrideWith(
      (ref) => FileAppAttestKeyStore.locatedBy(appAttestKeyFile),
    ),
    testBuildProvider.overrideWith(
      (ref) async =>
          await const MethodChannelInstallSource().read() ==
          InstallSource.testFlight,
    ),
    // The proxy's transport, one for every caller (#198).
    steadyProxyClientProvider.overrideWith((ref) {
      final client = SteadyProxyClient(
        config: SteadyProxyConfig.fromEnvironment(),
        appAttest: ref.watch(appAttestProvider),
        keyStore: ref.watch(appAttestKeyStoreProvider),
        // StoreKit's signed transaction, read for every request, so the
        // proxy checks the subscription itself (#182).
        subscriptionProof: MethodChannelProxySubscriptionProof(
          products: const [
            SteadySubscriptionIds.monthlyProduct,
            SteadySubscriptionIds.yearlyProduct,
          ],
        ),
        // A test install's record, in place of a subscription (#308).
        installProof: MethodChannelProxyInstallProof(),
      );
      ref.onDispose(client.close);
      return client;
    }),
    coachModelProvider.overrideWith(
      (ref) => HostedCoachModel(
        proxy: ref.watch(steadyProxyClientProvider),
        // Read before every request, so a later "no" stops the next one:
        // only a settled yes counts (a withdrawal being written is a no).
        consentGiven: () =>
            isCoachConsentGiven(ref.read(coachConsentGivenProvider)),
      ),
    ),
    // Food logging (#200): the log is Apple Health (the app's one Health
    // source), estimates go through the shared proxy client, and meals
    // waiting for theirs are in a device-only file.
    foodLogSupportAvailableProvider.overrideWithValue(true),
    foodLogRepositoryProvider.overrideWith((ref) {
      final health = ref.watch(healthKitRepositoryProvider);
      if (health == null) {
        throw StateError('Food logging needs Apple Health (iOS only)');
      }
      return HealthFoodLogRepository(health);
    }),
    foodEstimatorProvider.overrideWith(
      (ref) => HostedFoodEstimator(
        proxy: ref.watch(steadyProxyClientProvider),
        // Read before every estimate and right before its request, so a
        // later "no" stops the next one: only a settled yes counts (a
        // withdrawal being written is a no).
        consentGiven: () => isFoodEstimateConsentGiven(
          ref.read(foodEstimateConsentGivenProvider),
        ),
      ),
    ),
    // Whether the person agreed to what an estimate sends (#203): the
    // version of the consent text, in a device-only file.
    foodEstimateConsentRepositoryProvider.overrideWith(
      (ref) =>
          FileFoodEstimateConsentRepository.locatedBy(foodEstimateConsentFile),
    ),
    // Groups (#409): the member's secret in the Keychain, the consent in a
    // device-only file. Making a member goes through the shared proxy client
    // (App Attest); everything else over the groups client's own.
    groupsSupportAvailableProvider.overrideWithValue(true),
    groupsConsentRepositoryProvider.overrideWith(
      (ref) => FileGroupsConsentRepository.locatedBy(groupsConsentFile),
    ),
    groupsClientProvider.overrideWith((ref) {
      final client = GroupsClient(
        proxy: ref.watch(steadyProxyClientProvider),
        config: SteadyProxyConfig.fromEnvironment(),
        // Read before every request and right before it's sent: only a
        // settled yes counts.
        consentGiven: () =>
            isGroupsConsentGiven(ref.read(groupsConsentGivenProvider)),
      );
      ref.onDispose(client.close);
      return client;
    }),
    groupsMemberRepositoryProvider.overrideWith(
      (ref) => HostedGroupsMemberRepository(
        client: ref.watch(groupsClientProvider),
        store: KeychainGroupsCredentialsStore(),
        invites: KeychainGroupInviteStore(),
      ),
    ),
    // Stones and waves (#411), as that member. The notes are random IDs and
    // days in a device-only file; check-ins come from the shared store.
    groupsWeekRepositoryProvider.overrideWith(
      (ref) => HostedGroupsWeekRepository(
        client: ref.watch(groupsClientProvider),
        store: KeychainGroupsCredentialsStore(),
      ),
    ),
    groupsWeekNotesStoreProvider.overrideWith(
      (ref) => FileGroupsWeekNotesStore.locatedBy(groupsWeekFile),
    ),
    unlockedStickersStoreProvider.overrideWith(
      (ref) => FileUnlockedStickersStore.locatedBy(unlockedStickersFile),
    ),
    groupsCheckInRepositoryProvider.overrideWith(
      (ref) => CheckInRepositoryImpl(ref.watch(dailyMetricRepositoryProvider)),
    ),
    // Starting, joining and inviting (#410), as that member. The codes stay
    // in the Keychain too, so a working one can be shown again.
    groupsRepositoryProvider.overrideWith(
      (ref) => HostedGroupsRepository(
        client: ref.watch(groupsClientProvider),
        store: KeychainGroupsCredentialsStore(),
        invites: KeychainGroupInviteStore(),
      ),
    ),
    // Managing a group and leaving it forget its code too (#412).
    groupsManageRepositoryProvider.overrideWith(
      (ref) => HostedGroupsManageRepository(
        client: ref.watch(groupsClientProvider),
        store: KeychainGroupsCredentialsStore(),
        invites: KeychainGroupInviteStore(),
      ),
    ),
    // Wave notifications (#414): iOS's side over
    // `steady/wave_notifications`, the switch in a device-only file, and the
    // token sent as that member.
    waveNotificationsProvider.overrideWith(
      (ref) => MethodChannelWaveNotifications(),
    ),
    waveNotificationSettingsRepositoryProvider.overrideWith(
      (ref) => FileWaveNotificationSettingsRepository.locatedBy(
        waveNotificationsFile,
      ),
    ),
    groupsPushRepositoryProvider.overrideWith(
      (ref) => HostedGroupsPushRepository(
        client: ref.watch(groupsClientProvider),
        store: KeychainGroupsCredentialsStore(),
      ),
    ),
    pendingEstimateRepositoryProvider.overrideWith(
      (ref) => FilePendingEstimateRepository.locatedBy(pendingEstimatesFile),
    ),
    // Reading a Nutrition Facts label (#239): the camera and Vision on the
    // iPhone, over `steady/label_reader`. Free; the photo and its text
    // aren't sent anywhere.
    labelReaderProvider.overrideWith((ref) => MethodChannelLabelReader()),
    // Scanning a barcode (#238): VisionKit on the iPhone over
    // `steady/barcode`, then Open Food Facts, straight from the iPhone: the
    // barcode's number plus the request's usual metadata (a User-Agent
    // naming Steady, and the IP address any server sees), no account or
    // identifier. Free.
    barcodeScannerProvider.overrideWith((ref) => MethodChannelBarcodeScanner()),
    productLookupProvider.overrideWith((ref) => OpenFoodFactsProductLookup()),
    foodSearchProvider.overrideWith((ref) => OpenFoodFactsFoodSearch()),
    // Saved foods (#237): a device-only file, read by the + sheet, the
    // saved foods screen and Settings, and by the export through the same
    // instance, so the same file.
    savedFoodRepositoryProvider.overrideWith(
      (ref) => FileSavedFoodRepository.locatedBy(savedFoodsFile),
    ),
    exportSavedFoodRepositoryProvider.overrideWith(
      (ref) => ref.watch(savedFoodRepositoryProvider),
    ),
    // The export reads meals through the same instance (#371).
    exportMealRepositoryProvider.overrideWith(
      (ref) => ref.watch(mealRepositoryProvider),
    ),
    // My meals (#367): a device-only file like saved foods, never synced.
    // Logging one writes its items to Apple Health.
    mealRepositoryProvider.overrideWith(
      (ref) => FileMealRepository.locatedBy(mealsFile),
    ),
    // Estimates in the background (#231): the request runs under an iOS
    // background task, and a result that comes back while Steady isn't on
    // screen is a local notification. One channel, `steady/food_estimates`
    // (`app/ios/Runner/FoodEstimateChannel.swift`).
    foodEstimateNotificationsProvider.overrideWith(
      (ref) => MethodChannelFoodEstimateNotifications(),
    ),
    foodBackgroundWorkProvider.overrideWithValue(
      const MethodChannelBackgroundWork(),
    ),
    // Snap a photo (#230): the camera (the `camera` plugin, asked for
    // natively first on `steady/food_photo`), the system photo picker (no
    // photo-library permission), the shrink on an isolate, and the photo
    // waiting in caches until its estimate comes back.
    foodPhotoSourceProvider.overrideWith(
      (ref) => const MethodChannelFoodPhotoSource(),
    ),
    foodPhotoShrinkerProvider.overrideWithValue(const ImageFoodPhotoShrinker()),
    foodPhotoStoreProvider.overrideWith(
      (ref) => FileFoodPhotoStore.locatedBy(
        foodPhotosDirectory,
        excludeFromBackup:
            const MethodChannelFoodPhotoSource().excludeFromBackup,
      ),
    ),
    foodCameraFactoryProvider.overrideWithValue(PluginFoodCamera.new),
    // Describing a meal by voice (#202) uses the app's one recognizer.
    foodSpeechRecognizerProvider.overrideWith(
      (ref) => ref.watch(speechRecognizerProvider),
    ),
    // The coach's context (#80) reads the other features through their own
    // repositories: the same instances, so the same stores (the shared
    // daily-metrics store, the device-only craving file, live Health).
    coachCheckInRepositoryProvider.overrideWith(
      (ref) => ref.watch(checkInRepositoryProvider),
    ),
    coachMetricsRepositoryProvider.overrideWith(
      (ref) => ref.watch(metricsRepositoryProvider),
    ),
    coachHealthKitRepositoryProvider.overrideWith(
      (ref) => ref.watch(healthKitRepositoryProvider),
    ),
    coachCravingRepositoryProvider.overrideWith(
      (ref) => ref.watch(cravingRepositoryProvider),
    ),
  ],
  // Usage events go to PostHog only through the sink main.dart builds on a
  // known install with a key; everywhere else they go nowhere.
  analyticsProvider.overrideWith(
    (ref) => ref.watch(postHogAnalyticsProvider) ?? const NoAnalytics(),
  ),
  // The iCloud account status (#53). Until CloudKit is configured (the
  // `SteadyCloudKitEnabled` Info.plist flag, flipped by #43), the native
  // side answers `notConfigured`, which never blocks the app.
  accountStatusRepositoryProvider.overrideWith(
    (ref) => MethodChannelAccountStatusRepository(),
  ),
  // On iOS every check-in made in the app reschedules the check-in
  // reminder (#211), so checking in cancels tonight's.
  checkInRepositoryProvider.overrideWith((ref) {
    final repository = CheckInRepositoryImpl(
      ref.watch(dailyMetricRepositoryProvider),
    );
    if (!isIOS) return repository;
    return RemindingCheckInRepository(
      repository,
      afterLog: (day) {
        startReminderSync(
          ref.read(reminderSyncProvider.notifier).checkInLoggedInApp(day),
        );
        startGroupsWeekSync(ref.read(groupsWeekSyncProvider.notifier));
      },
    );
  }),
  // Groups' day is the check-in's, so both move on at midnight and on
  // return to Steady (`main.dart`).
  groupsTodayProvider.overrideWith((ref) => ref.watch(checkInTodayProvider)),
  // The days with a stone, for the stickers they bring (#474): the shared
  // store in one read, and never which kind of stone.
  stoneDaysReaderProvider.overrideWith((ref) {
    final metrics = ref.watch(metricsRepositoryProvider);
    return (from, to) async => switch (await metrics.getRange(from, to)) {
      Ok(:final value) => Ok({
        for (final day in value)
          if (day.loggingStatus
              case LoggingStatus.logged || LoggingStatus.partial)
            DateTime(day.date.year, day.date.month, day.date.day),
      }),
      Err(:final failure) => Err(failure),
    };
  }),
  metricsRepositoryProvider.overrideWith(
    (ref) => MetricsRepositoryImpl(ref.watch(dailyMetricRepositoryProvider)),
  ),
  // checkin's share card reads the week through metrics' read-only
  // interface: the same instance, so the same shared store.
  weekMetricsRepositoryProvider.overrideWith(
    (ref) => ref.watch(metricsRepositoryProvider),
  ),
  pdfImportRepositoryProvider.overrideWith(
    (ref) => PdfImportRepositoryImpl(
      parser: CalAIParser(),
      dailyMetrics: ref.watch(dailyMetricRepositoryProvider),
    ),
  ),
  // data_export has no `*_data` package: it only reads, through the shared
  // store's domain interface, so it binds straight to that store.
  exportDailyMetricRepositoryProvider.overrideWith(
    (ref) => ref.watch(dailyMetricRepositoryProvider),
  ),
  // The history's live Health read: the app's one Health source, so `null`
  // (no Health) everywhere but iOS. Read only, never written anywhere.
  metricsHealthKitRepositoryProvider.overrideWith(
    (ref) => ref.watch(healthKitRepositoryProvider),
  ),
  // The workout week's live read of Health's workouts (#294) and the plan
  // screens' recorded types (#292, `workoutTypesReaderProvider` derives from
  // it): the same one Health source, `null` off iOS. Read only.
  workoutsHealthKitRepositoryProvider.overrideWith(
    (ref) => ref.watch(healthKitRepositoryProvider),
  ),
];
