/// Screen views and time on screen, for usage sharing
/// (`usage_sharing.dart`): which screen the person is on, how long they
/// stayed, and which one they left the app from.
///
/// `SteadyApp` (`main.dart`) feeds a [ScreenTracker] the router's top route
/// on every navigation, and the app going to the background and coming
/// back. Screens are named by their route's path template
/// ([analyticsScreenFor]), never the location: `/checkin/2026-12-08` holds
/// a date, `/checkin/:date` doesn't.
library;

import 'package:analytics/analytics.dart';

/// The [AnalyticsScreen] for a route's path template, as go_router's
/// `GoRouterState.fullPath` gives it. [AnalyticsScreen.other] for a route
/// this doesn't know; `app/test/screen_tracking_test.dart` fails when a
/// route in `app_router.dart` has no screen here.
AnalyticsScreen analyticsScreenFor(String? fullPath) => switch (fullPath) {
  '/' => AnalyticsScreen.today,
  '/checkin/:date' => AnalyticsScreen.checkIn,
  '/craving' => AnalyticsScreen.craving,
  '/weight' => AnalyticsScreen.logWeight,
  '/metrics/:metric' => AnalyticsScreen.metricDetail,
  '/food/log' => AnalyticsScreen.foodLog,
  '/food/photo' => AnalyticsScreen.foodPhoto,
  '/film' => AnalyticsScreen.danceCamera,
  '/food/entries/:entryId' => AnalyticsScreen.foodEntry,
  '/food/saved' => AnalyticsScreen.savedFoods,
  '/food/meals/new' => AnalyticsScreen.createMeal,
  '/food/meals/:mealId' => AnalyticsScreen.editMeal,
  '/food/review/:mealId' => AnalyticsScreen.foodReview,
  '/workouts/plan' => AnalyticsScreen.workoutPlan,
  '/workouts/log' => AnalyticsScreen.logWorkout,
  '/workouts/links' => AnalyticsScreen.workoutLinks,
  '/workouts/setup' => AnalyticsScreen.workoutSetup,
  '/recap' => AnalyticsScreen.weeklyRecap,
  '/notifications' => AnalyticsScreen.notifications,
  '/week' => AnalyticsScreen.week,
  '/week/days' => AnalyticsScreen.everyDay,
  '/week/calculator' => AnalyticsScreen.calorieCalculator,
  '/import' => AnalyticsScreen.import,
  '/coach' => AnalyticsScreen.coach,
  '/coach/chat' => AnalyticsScreen.coachChat,
  '/coach/sessions/:sessionId' => AnalyticsScreen.coachTranscript,
  '/weekly-check-in' => AnalyticsScreen.coachWeekly,
  '/coach-consent' => AnalyticsScreen.coachConsent,
  '/subscribe' => AnalyticsScreen.paywall,
  '/food-consent' => AnalyticsScreen.foodEstimateConsent,
  '/groups-consent' => AnalyticsScreen.groupsConsent,
  '/groups' => AnalyticsScreen.groups,
  '/groups/start' => AnalyticsScreen.groupStart,
  '/groups/join' => AnalyticsScreen.groupJoin,
  '/groups/:groupId' => AnalyticsScreen.group,
  '/groups/:groupId/invite' => AnalyticsScreen.groupInvite,
  '/groups/:groupId/manage' => AnalyticsScreen.groupManage,
  '/groups/:groupId/rules' => AnalyticsScreen.groupRules,
  '/wave-notifications' => AnalyticsScreen.waveNotifications,
  '/settings' => AnalyticsScreen.settings,
  '/settings/about-me' => AnalyticsScreen.aboutMe,
  '/onboarding' => AnalyticsScreen.onboarding,
  _ => AnalyticsScreen.other,
};

/// Records `screen_viewed` when a screen comes up and `screen_left`, with
/// whole seconds on it, when it goes: for another screen, or to the
/// background. Coming back to the foreground views the same screen again,
/// so each stretch of use is counted once.
final class ScreenTracker {
  /// Creates the tracker, recording through [analytics]. [clock] is for
  /// tests.
  ScreenTracker(this._analytics, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final Analytics _analytics;
  final DateTime Function() _clock;

  AnalyticsScreen? _current;
  DateTime? _since;
  bool _away = false;

  /// The screen on top now, `null` before the first [show].
  AnalyticsScreen? get current => _current;

  /// [screen] is now on top. Nothing if it already was (a rebuild, or a
  /// change inside the same screen). While in the background it's only
  /// remembered, and viewed on [foreground].
  void show(AnalyticsScreen screen) {
    if (screen == _current) return;
    if (!_away) _leave(backgrounded: false);
    _current = screen;
    if (!_away) _view();
  }

  /// The app went to the background: the current screen is left.
  void background() {
    if (_away) return;
    _away = true;
    _leave(backgrounded: true);
  }

  /// The app came back: the current screen is viewed again.
  void foreground() {
    if (!_away) return;
    _away = false;
    if (_current != null) _view();
  }

  void _view() {
    _since = _clock();
    _analytics.record(AnalyticsEvent.screenViewed(_current!));
  }

  void _leave({required bool backgrounded}) {
    final (current, since) = (_current, _since);
    if (current == null || since == null) return;
    _since = null;
    _analytics.record(
      AnalyticsEvent.screenLeft(
        screen: current,
        seconds: _clock().difference(since).inSeconds,
        backgrounded: backgrounded,
      ),
    );
  }
}
