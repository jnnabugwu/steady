import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:account_presentation/account_presentation.dart';
import 'package:analytics/analytics.dart'
    show AnalyticsButton, AnalyticsEvent, analyticsProvider;
import 'package:announcements_presentation/announcements_presentation.dart'
    show announcementCandidatesProvider;
import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:coach_presentation/coach_presentation.dart'
    show
        coachAvailabilityProvider,
        coachModelProvider,
        coachNudgeProvider,
        coachRepositoryProvider,
        coachSupportAvailableProvider,
        weeklyReadinessProvider;
import 'package:daily_metrics_data/daily_metrics_data.dart';
import 'package:failures/failures.dart';
import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_log_presentation/food_log_presentation.dart'
    show
        FoodEstimateReadyBanner,
        foodEstimateNotificationsProvider,
        foodLogSupportAvailableProvider,
        pendingMealsProvider;
import 'package:go_router/go_router.dart';
import 'package:groups_presentation/groups_presentation.dart'
    show
        groupsSupportAvailableProvider,
        groupsWeekSyncProvider,
        waveNotificationsProvider,
        waveNotificationsSyncProvider;
import 'package:onboarding_presentation/onboarding_presentation.dart'
    show onboardingRepositoryProvider;
import 'package:path_provider/path_provider.dart';
import 'package:reminder_presentation/reminder_presentation.dart'
    show
        reminderSchedulerProvider,
        reminderSupportAvailableProvider,
        reminderSyncProvider;
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/app_router.dart';
import 'package:steady/appearance.dart';
import 'package:steady/cal_ai_health_card.dart';
import 'package:steady/check_in_reminders.dart';
import 'package:steady/early_coach_offer.dart';
import 'package:steady/groups_links.dart';
import 'package:steady/groups_sync.dart';
import 'package:steady/health_access.dart';
import 'package:steady/health_nudge.dart';
import 'package:steady/notification_opens.dart';
import 'package:steady/notifications.dart';
import 'package:steady/onboarding.dart';
import 'package:steady/pdfium.dart';
import 'package:steady/providers.dart';
import 'package:steady/remote_changes.dart';
import 'package:steady/review_prompt.dart';
import 'package:steady/screen_tracking.dart';
import 'package:steady/usage_sharing.dart';
import 'package:steady/workout_reminders.dart';
import 'package:subscription_data/subscription_data.dart';
import 'package:subscription_presentation/subscription_presentation.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:workout_reminder_presentation/workout_reminder_presentation.dart'
    show
        workoutReminderSchedulerProvider,
        workoutReminderSupportAvailableProvider,
        workoutReminderSyncProvider;
import 'package:workouts_presentation/workouts_presentation.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configurePdfium();
  // Usage sharing (usage_sharing.dart): built only with a
  // PostHog key, on iOS. Whether this install may send anything is checked
  // in the background; events recorded meanwhile wait for the answer.
  final postHog = Platform.isIOS && postHogKey.isNotEmpty
      ? PostHogAnalytics(
          client: const PosthogFlutterClient(
            key: postHogKey,
            host: postHogHost,
          ),
          installSource: const MethodChannelInstallSource(),
          store: const FileUsageSharingStore(usageSharingFile),
        )
      : null;
  // Built before runApp so the one-time migration below writes through the
  // same shared repository instance the app then uses.
  // Read before the first frame, so the app never opens in the wrong colors.
  const appearanceStore = FileAppearanceStore(appearanceFile);
  final appearance = await appearanceStore.read().timeout(
    const Duration(seconds: 1),
    onTimeout: () => AppearanceSettings.initial,
  );
  final container = ProviderContainer(
    overrides: [
      ...appProviderOverrides,
      dailyMetricStoreProvider.overrideWithValue(DailyMetricStore.swiftData),
      calAiCardSnoozeStoreProvider.overrideWithValue(
        FileCalAiCardSnoozeStore(calAiCardSnoozeFile),
      ),
      healthNudgeSnoozeStoreProvider.overrideWithValue(
        FileCalAiCardSnoozeStore(healthNudgeSnoozeFile),
      ),
      notificationsSeenStoreProvider.overrideWithValue(
        FileNotificationsSeenStore(notificationsSeenFile),
      ),
      reviewAskedStoreProvider.overrideWithValue(
        const FileReviewAskedStore(reviewPromptFile),
      ),
      appearanceStoreProvider.overrideWithValue(appearanceStore),
      launchAppearanceProvider.overrideWithValue(appearance),
      // Off in tests, which wait for screens to stop moving.
      charlesIdlesProvider.overrideWithValue(true),
      if (postHog != null) postHogAnalyticsProvider.overrideWithValue(postHog),
    ],
  );
  if (postHog != null) unawaited(postHog.status);
  unawaited(_configurePurchases(container));
  unawaited(_recordCoachAvailability(container));
  await _recordEarlyCoachUser(container);
  await _migrateInterimFileStore(container);
  await _clearLegacyHealthFields(container);
  runApp(
    UncontrolledProviderScope(container: container, child: const SteadyApp()),
  );
}

/// Decides, once per install, whether the person used the coach on 1.0
/// (#188, `early_coach_offer.dart`), before the first frame. iOS only,
/// where both stores are bound. A failed read is logged, not fatal, and
/// the next launch tries again. The timeout only stops the wait, not the
/// check: one that finishes later still decides, but counts only sessions
/// that started before this launch, so none 1.1.0 adds meanwhile.
Future<void> _recordEarlyCoachUser(ProviderContainer container) async {
  final flag = container.read(earlyCoachUserRepositoryProvider);
  if (flag == null || !container.read(coachSupportAvailableProvider)) return;
  try {
    await recordEarlyCoachUser(
      flag: flag,
      coach: container.read(coachRepositoryProvider),
      launchedAt: DateTime.now(),
    ).timeout(const Duration(seconds: 1));
  } on Object catch (error, stackTrace) {
    developer.log(
      'Early coach user check failed',
      name: 'steady.subscription',
      error: error,
      stackTrace: stackTrace,
    );
  }
}

/// Sets RevenueCat up once, at launch (#181), so the first subscription
/// read is quick. iOS only, where the subscription is bound; a build with
/// no `REVENUECAT_API_KEY` does nothing. A failure is logged, not fatal:
/// the next subscription call tries again.
Future<void> _configurePurchases(ProviderContainer container) async {
  if (!container.read(subscriptionSupportAvailableProvider)) return;
  final repository = container.read(subscriptionRepositoryProvider);
  if (repository is! RevenueCatSubscriptionRepository ||
      repository.config == null) {
    return;
  }
  if (await repository.configure() case Err(:final failure)) {
    developer.log(
      'Purchases setup failed: ${failure.message}',
      name: 'steady.subscription',
      error: failure.cause ?? failure,
    );
  }
}

/// Records `coach_availability` once per launch: whether the coach can run
/// on this iPhone, and if not, why (usage sharing). The check is local
/// only (a proxy address in the build, App Attest): no network call.
/// Skipped where there's no coach or sharing isn't on.
Future<void> _recordCoachAvailability(ProviderContainer container) async {
  final analytics = container.read(postHogAnalyticsProvider);
  if (analytics == null || !container.read(coachSupportAvailableProvider)) {
    return;
  }
  try {
    if (await analytics.status != UsageSharingStatus.on) return;
    final result = await container.read(coachModelProvider).checkAvailability();
    analytics.record(
      AnalyticsEvent.coachAvailability(reason: coachAvailabilityReason(result)),
    );
  } on Object catch (error, stackTrace) {
    developer.log(
      'Coach availability check failed',
      name: 'steady.usage',
      error: error,
      stackTrace: stackTrace,
    );
  }
}

/// Moves rows from the interim JSON file store into SwiftData, once (the
/// file is renamed afterwards). Any failure, including the support
/// directory lookup throwing, is logged, not fatal: the app still starts,
/// and the file is left in place, so the next launch retries.
Future<void> _migrateInterimFileStore(ProviderContainer container) async {
  final Result<int> result;
  try {
    final supportDir = await getApplicationSupportDirectory();
    result = await migrateFileStore(
      File('${supportDir.path}/daily_metrics.json'),
      container.read(dailyMetricRepositoryProvider),
    );
  } on Object catch (error, stackTrace) {
    developer.log(
      'Daily metrics migration failed',
      name: 'steady',
      error: error,
      stackTrace: stackTrace,
    );
    return;
  }
  switch (result) {
    case Ok(value: 0):
      break;
    case Ok(:final value):
      developer.log('Migrated $value rows into SwiftData', name: 'steady');
    case Err(:final failure):
      developer.log(
        'Daily metrics migration failed: ${failure.message}',
        name: 'steady',
        error: failure.cause ?? failure,
      );
  }
}

/// Removes Apple Health values an older build stored in the iCloud-synced
/// store (`clearLegacyHealthFields`; App Store 5.1.3(ii)). Runs on every
/// launch, after the file migration so anything it copied is cleaned too:
/// once the store is clean it's one range read and no writes. Only on the
/// SwiftData store (iOS and macOS, CloudKit-backed); the in-memory store
/// has nothing an older build could have left. Any failure is logged, not
/// fatal, and the next launch retries.
Future<void> _clearLegacyHealthFields(ProviderContainer container) async {
  if (!Platform.isIOS && !Platform.isMacOS) return;
  if (container.read(dailyMetricStoreProvider) != DailyMetricStore.swiftData) {
    return;
  }
  final Result<int> result;
  try {
    result = await clearLegacyHealthFields(
      container.read(dailyMetricRepositoryProvider),
    );
  } on Object catch (error, stackTrace) {
    developer.log(
      'Clearing stored Apple Health values failed',
      name: 'steady',
      error: error,
      stackTrace: stackTrace,
    );
    return;
  }
  switch (result) {
    case Ok(value: 0):
      break;
    case Ok(:final value):
      developer.log(
        'Cleared stored Apple Health values from $value rows',
        name: 'steady',
      );
    case Err(:final failure):
      developer.log(
        'Clearing stored Apple Health values failed: ${failure.message}',
        name: 'steady',
        error: failure.cause ?? failure,
      );
  }
}

/// Root widget. DI is wired by the `ProviderScope` in [main] (see
/// `providers.dart`); routing comes from [routerProvider] (see
/// `app_router.dart`).
///
/// Also re-checks the iCloud account status whenever the app returns to the
/// foreground: the user may have just signed in (or out) in Settings. This
/// lives at the app root rather than in the banner, so a change made while
/// Steady is in the background is caught on any screen. The status never
/// redirects (CLAUDE.md §7); it only shows or hides the home screen's
/// iCloud sync banner.
///
/// It also rolls "today" (`checkInTodayProvider`) over to the new day, from
/// a timer set for the next local midnight and on every return to the
/// foreground, so the Today screen and its date-keyed cards don't stay on
/// yesterday when left open overnight.
///
/// It also starts [dailyMetricsRemoteRefreshProvider], so screens re-read
/// the store when CloudKit syncs in another device's rows (#73).
///
/// It also turns the app dark at 6 PM and light at 6 AM (#489,
/// `appearance.dart`): [appLookProvider] keeps the time, and this looks again
/// on every return to the foreground, when the iPhone's own light or dark
/// setting changes, and when a camera screen that held the change closes.
///
/// It also refreshes Apple Health (iOS only, `health_access.dart`) once at
/// launch and again on every return to the foreground: once Health's
/// permission sheet has been shown, the screens showing Health values read
/// them live again, so today's steps stay current. It **never asks** for
/// permission: only a screen that says why does (onboarding, Settings,
/// Today's "Connect Apple Health"). Nothing is synced or stored.
/// Fire-and-forget: it never blocks the first frame, and a failure is
/// logged by the controller, not thrown. On macOS Health isn't bound, so
/// the call is a no-op.
///
/// It also keeps the check-in reminder (#211, iPhone only) in step: at
/// launch, on every return to the foreground, and as soon as an answer
/// given on the notification arrives while Steady is running, it saves
/// any answers waiting from the notification and schedules the next week
/// (`check_in_reminders.dart`). Fire-and-forget, like Health's refresh.
///
/// It also decides, once per launch, whether onboarding shows
/// (`onboarding.dart`): only on an ordinary launch (the platform's initial
/// route is `/`), when the record says not completed, and only if Today is
/// still showing when the answer comes. Today draws first; the flow
/// replaces it with `go`. Nothing re-checks afterwards, so the person is
/// never sent back into it during the session. Where onboarding isn't
/// bound (macOS, most tests), nothing is read.
///
/// It also keeps food estimates going in the background (#231, iPhone
/// only): at launch and on every return to the foreground it sends again
/// every meal still waiting for its estimate (one iOS stopped when it
/// suspended Steady, or one from before a relaunch), and a tap on a ready
/// estimate's notification, whether it launched Steady or arrived while
/// running, opens that meal's review. An estimate that comes back while
/// Steady is on screen gets the in-app banner ([FoodEstimateReadyBanner]),
/// laid over every screen at the top.
///
/// It also opens Groups invite links (#413, `groups_links.dart`). iOS hands
/// a universal link to Flutter once the first frame is up, whether it
/// launched Steady or found it running, and this takes it before the router
/// does, so the code in it is never part of a location. On a first launch it
/// waits for the onboarding decision, so Join opens over onboarding and Back
/// returns there. Where Groups aren't bound, a link goes home.
///
/// It also keeps wave notifications (#414, iPhone only) in step: at launch
/// and on every return to the foreground it tells Steady's server where
/// waves go, or to stop, if that changed or didn't get through
/// ([waveNotificationsSyncProvider], silent). A tap on a wave, whether it
/// launched Steady or arrived while running, opens its group.
///
/// It also records which notification was tapped (`notification_opened`,
/// `notification_opens.dart`, iPhone only), at launch, on every return to the
/// foreground and when one is tapped while running.
///
/// It also tracks screens for usage sharing (`screen_tracking.dart`): the
/// router's top route on every navigation, and the app going to the
/// background and coming back, so time on each screen and the screen the
/// app was left from are known. Through `analyticsProvider`, so nothing is
/// sent unless usage sharing is on.
class SteadyApp extends ConsumerStatefulWidget {
  /// Creates the root widget. Must sit under a `ProviderScope`.
  const SteadyApp({super.key});

  @override
  ConsumerState<SteadyApp> createState() => _SteadyAppState();
}

class _SteadyAppState extends ConsumerState<SteadyApp>
    with WidgetsBindingObserver {
  late final AppLifecycleListener _lifecycle;
  Timer? _midnight;
  OnboardingLaunchCheck? _onboardingCheck;

  /// Done once this launch's onboarding decision has been acted on.
  Future<void> _onboardingDecided = Future.value();
  StreamSubscription<void>? _reminderAnswers;
  StreamSubscription<void>? _workoutReminderAnswers;
  StreamSubscription<void>? _estimatesOpened;
  StreamSubscription<void>? _waveOpened;
  StreamSubscription<void>? _notificationOpened;
  late final ScreenTracker _screens = ScreenTracker(
    ref.read(analyticsProvider),
  );
  late final GoRouter _router = ref.read(routerProvider);

  @override
  void initState() {
    super.initState();
    // Before the router's own observer, so invite links come here first.
    WidgetsBinding.instance.addObserver(this);
    final launched = Uri.tryParse(
      WidgetsBinding.instance.platformDispatcher.defaultRouteName,
    );
    if (launched != null && isGroupInviteLink(launched)) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => unawaited(_openInvite(launched)),
      );
    }
    // keepAlive, so one read keeps it listening for the app's lifetime.
    ref.read(dailyMetricsRemoteRefreshProvider);
    _lifecycle = AppLifecycleListener(
      onPause: _screens.background,
      onResume: () {
        _screens.foreground();
        // At once: nobody was looking when it turned 6.
        ref.read(appLookProvider.notifier).checkLook(fade: false);
        unawaited(
          ref.read(accountStatusControllerProvider.notifier).recheckAccount(),
        );
        _refreshHealth();
        _rollOverDay();
        _syncReminders();
        _syncWorkoutReminders();
        _resumeFoodEstimates();
        _syncGroupsWeek();
        _syncWaves();
        unawaited(_recordOpenedNotifications());
        // Who an announcement is for can change while away (the reminder
        // turned on, onboarding finished). Only once something has read it.
        if (ref.exists(announcementCandidatesProvider)) {
          ref.invalidate(announcementCandidatesProvider);
        }
        // Local and cheap (no network): consent may have changed meanwhile
        // (Settings → Coach, #153).
        if (ref.read(coachSupportAvailableProvider)) {
          ref.invalidate(coachAvailabilityProvider);
        }
        // A renewal, a cancellation or a refund happens outside the app
        // (#183). Only re-read once something has read it.
        if (ref.read(subscriptionSupportAvailableProvider) &&
            ref.exists(subscriptionStatusControllerProvider)) {
          unawaited(
            ref
                .read(subscriptionStatusControllerProvider.notifier)
                .refreshSubscription(),
          );
        }
      },
    );
    _refreshHealth();
    _scheduleMidnight();
    _startCheckInReminders();
    _startWorkoutReminders();
    _startFoodEstimates();
    _syncGroupsWeek();
    _startWaves();
    _startNotificationOpens();
    _showOnboardingIfDue();
    _router.routerDelegate.addListener(_trackScreen);
    // The first route is set by the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => _trackScreen());
  }

  @override
  void didChangePlatformBrightness() =>
      ref.read(appLookProvider.notifier).checkLook();

  @override
  Future<bool> didPushRouteInformation(RouteInformation routeInformation) {
    final link = routeInformation.uri;
    if (!isGroupInviteLink(link)) return SynchronousFuture(false);
    unawaited(_openInvite(link));
    return SynchronousFuture(true);
  }

  Future<void> _openInvite(Uri link) async {
    await _onboardingDecided;
    if (!mounted) return;
    if (!ref.read(groupsSupportAvailableProvider)) {
      return _router.go(const HomeRoute().location);
    }
    openGroupInvite(_router, groupInviteCodeFrom(link));
  }

  /// Tells [_screens] which screen is on top: the top route's path
  /// template (`GoRouterState.fullPath`), pushed routes included.
  void _trackScreen() {
    if (!mounted || _router.routerDelegate.currentConfiguration.isEmpty) {
      return;
    }
    final screen = analyticsScreenFor(_router.state.fullPath);
    _screens.show(screen);
    final look = ref.read(appLookProvider.notifier);
    keepsLook(screen) ? look.holdLook() : look.releaseLook();
  }

  /// Syncs the check-in reminder now, and again whenever an answer arrives
  /// while Steady is running. Nothing where it isn't bound (the Mac, tests
  /// that don't opt in).
  void _startCheckInReminders() {
    if (!ref.read(reminderSupportAvailableProvider)) return;
    _reminderAnswers = ref
        .read(reminderSchedulerProvider)
        .answersArrived
        .listen((_) => _syncReminders());
    _syncReminders();
  }

  void _syncReminders() {
    if (!ref.read(reminderSupportAvailableProvider)) return;
    startReminderSync(
      ref.read(reminderSyncProvider.notifier).syncCheckInReminders(),
    );
  }

  /// Syncs the workout reminders (#295) now, whenever a lock-screen answer
  /// arrives while Steady is running, and whenever the plan or a "yes"
  /// changes (so an answer given in the app drops tonight's question).
  /// Nothing where they aren't bound (the Mac, tests that don't opt in).
  void _startWorkoutReminders() {
    if (!ref.read(workoutReminderSupportAvailableProvider)) return;
    _workoutReminderAnswers = ref
        .read(workoutReminderSchedulerProvider)
        .answersArrived
        .listen((_) => _syncWorkoutReminders());
    ref.listenManual(workoutsControllerProvider, (previous, next) {
      if (next.hasValue && previous?.value != next.value) {
        _syncWorkoutReminders();
      }
    });
    _syncWorkoutReminders();
  }

  void _syncWorkoutReminders() {
    if (!ref.read(workoutReminderSupportAvailableProvider)) return;
    startWorkoutReminderSync(
      ref.read(workoutReminderSyncProvider.notifier).syncWorkoutReminders(),
    );
  }

  /// Sends the person's stones to their groups and reads who waved (#411),
  /// after [_rollOverDay] has set the day. For someone in a group this is
  /// also what counts as opening Steady, stones or not.
  void _syncGroupsWeek() =>
      startGroupsWeekSync(ref.read(groupsWeekSyncProvider.notifier));

  /// Resumes waiting food estimates now, and opens the review of any meal
  /// whose notification was tapped, now (a tap that launched Steady) and
  /// whenever one is tapped while running. Nothing where food logging
  /// isn't bound (the Mac, tests that don't opt in).
  void _startFoodEstimates() {
    if (!ref.read(foodLogSupportAvailableProvider)) return;
    _estimatesOpened = ref
        .read(foodEstimateNotificationsProvider)
        ?.mealsOpened
        .listen((_) => unawaited(_openTappedEstimates()));
    _resumeFoodEstimates();
  }

  void _resumeFoodEstimates() {
    if (!ref.read(foodLogSupportAvailableProvider)) return;
    unawaited(ref.read(pendingMealsProvider.notifier).resumePendingEstimates());
    // After the frame, so the router has its location.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(_openTappedEstimates()),
    );
  }

  /// Opens the review of each meal whose notification was tapped (the last
  /// one ends up on top).
  Future<void> _openTappedEstimates() async {
    final notifications = ref.read(foodEstimateNotificationsProvider);
    if (notifications == null) return;
    final opened = await notifications.takeOpenedMeals();
    if (!mounted) return;
    for (final mealId in opened.fold((_) => const <String>[], (ids) => ids)) {
      openFoodEstimateReview(_router, mealId);
    }
  }

  /// Syncs wave notifications now, and opens the group of a tapped wave, now
  /// (a tap that launched Steady) and whenever one is tapped while running.
  /// Nothing where Groups aren't bound (the Mac, tests that don't opt in).
  void _startWaves() {
    _waveOpened = ref
        .read(waveNotificationsProvider)
        ?.waveOpened
        .listen((_) => unawaited(_openTappedWave()));
    _syncWaves();
  }

  void _syncWaves() {
    if (ref.read(waveNotificationsProvider) == null) return;
    unawaited(
      ref.read(waveNotificationsSyncProvider.notifier).syncWaveNotifications(),
    );
    // After the frame, so the router has its location.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(_openTappedWave()),
    );
  }

  Future<void> _openTappedWave() async {
    final opened = await ref.read(waveNotificationsProvider)?.takeOpenedGroup();
    if (!mounted) return;
    if (opened case Ok(value: final groupId?)) openWavedGroup(_router, groupId);
  }

  /// Records the notifications tapped, now (one that launched Steady) and
  /// whenever one is tapped while running. Nothing where they aren't bound.
  void _startNotificationOpens() {
    _notificationOpened = ref
        .read(notificationOpensProvider)
        ?.opened
        .listen((_) => unawaited(_recordOpenedNotifications()));
    unawaited(_recordOpenedNotifications());
  }

  Future<void> _recordOpenedNotifications() async {
    final opened = await ref.read(notificationOpensProvider)?.takeOpened();
    if (!mounted || opened == null) return;
    final analytics = ref.read(analyticsProvider);
    for (final kind in opened) {
      analytics.record(AnalyticsEvent.notificationOpened(kind: kind));
    }
  }

  /// The once-per-launch onboarding decision (see the class comment). The
  /// read starts now, alongside the first frame; the answer is acted on
  /// after that frame, so the router has its initial location.
  void _showOnboardingIfDue() {
    if (!ref.read(onboardingSupportAvailableProvider)) return;
    // The route the platform launched with: `/` unless it was a link.
    final initial = WidgetsBinding.instance.platformDispatcher.defaultRouteName;
    if (initial != const HomeRoute().location) return;
    final check = _onboardingCheck = OnboardingLaunchCheck(
      ref.read(onboardingRepositoryProvider),
    );
    final decided = Completer<void>();
    _onboardingDecided = decided.future;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (await check.due && mounted) _showOnboarding();
      decided.complete();
    });
  }

  void _showOnboarding() {
    // The person may have moved on while it was read: leave them there.
    if (_router.routerDelegate.currentConfiguration.isEmpty ||
        _router.state.matchedLocation != const HomeRoute().location) {
      return;
    }
    _router.go(const OnboardingRoute().location);
  }

  /// Moves `checkInTodayProvider` to the new day if the date has changed,
  /// then sets the timer for the next midnight again. The coach's nudge is
  /// read again too: it depends on the day (Friday to Sunday, "Not tonight"
  /// lasts one day, a new week begins on Friday), and its clock is a plain
  /// function Riverpod can't watch for a change of date.
  void _rollOverDay() {
    ref.read(checkInTodayProvider.notifier).refreshToday();
    if (ref.read(coachSupportAvailableProvider)) {
      ref
        ..invalidate(weeklyReadinessProvider)
        ..invalidate(coachNudgeProvider);
    }
    _scheduleMidnight();
  }

  /// Rolls the day over at the next local midnight, so a Today screen left
  /// open overnight moves to the new date. Owned by this widget, so it ends
  /// with the app.
  void _scheduleMidnight() {
    _midnight?.cancel();
    _midnight = Timer(
      ref.read(checkInTodayProvider.notifier).untilNextMidnight(),
      _rollOverDay,
    );
  }

  void _refreshHealth() {
    unawaited(
      ref.read(healthAccessControllerProvider.notifier).refreshHealthData(),
    );
    // A workout recorded while Steady was away (#294): the workout week
    // reads Health's workouts again.
    if (ref.read(workoutsSupportAvailableProvider)) {
      ref.invalidate(recordedWorkoutsProvider);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.routerDelegate.removeListener(_trackScreen);
    _midnight?.cancel();
    _onboardingCheck?.cancel();
    unawaited(_reminderAnswers?.cancel());
    unawaited(_workoutReminderAnswers?.cancel());
    unawaited(_estimatesOpened?.cancel());
    unawaited(_waveOpened?.cancel());
    unawaited(_notificationOpened?.cancel());
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return SteadyLook(
      brightness: ref.watch(appBrightnessProvider),
      fade: ref.watch(appLookProvider).fades && !still
          ? SteadyLook.fadeDuration
          : Duration.zero,
      builder: _app,
    );
  }

  Widget _app(
    BuildContext context,
    ThemeData theme,
    Widget Function(BuildContext context, Widget child) surface,
  ) {
    return ShadcnApp.router(
      title: 'Steady',
      theme: theme,
      // Around every dialog and sheet too, not only the pages.
      surfaceBuilder: surface,
      routerConfig: _router,
      // An estimate that came back while Steady is on screen (#231): the
      // banner over every screen, at the top. Renders nothing otherwise.
      // Tapping outside a field closes the keyboard, on every screen (#382).
      builder: (context, child) => DismissKeyboardOnTap(
        child: Stack(
          children: [
            ?child,
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: FoodEstimateReadyBanner(
                onReview: (mealId) {
                  ref
                      .read(analyticsProvider)
                      .record(
                        AnalyticsEvent.buttonTapped(
                          AnalyticsButton.reviewFoodEstimateBanner,
                        ),
                      );
                  openFoodEstimateReview(_router, mealId);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
