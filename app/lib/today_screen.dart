/// The Today screen (issue #70), the Today tab's root at `/`, in the Pass 02
/// "Native Glass" layout (artboard A2).
///
/// The app layer only composes it: every card comes from its own feature's
/// `*_presentation` package, and no feature imports another's (CLAUDE.md
/// §2–3, §5). Top to bottom:
///
/// 1. The header: today's date in teal, a bell to the notification center
///    ([TodayScreen.notifications], #480, iPhone only) and a gear
///    [GlassIconButton] that opens Settings. The time-of-day greeting is
///    Charles's, on the week card. The Cal AI PDF import is in Settings
///    (#370).
/// 2. The account feature's [ICloudSyncBanner], which renders nothing
///    unless iCloud isn't syncing.
/// 3. This week and tonight's check-in: checkin's [TodayWeekCard], where
///    Charles asks and tonight's stone is the check-in button, with Apple
///    Health's calories eaten passed in on the iPhone (other apps' win over
///    an import's there, #138, and the food logged in Steady is added, #199,
///    as on the metric tiles). Its Share opens the
///    Story share card ([TodayScreen.onShareWeekRequested]).
/// 4. The evening reminder's one offer, reminder's [ReminderOfferCard]
///    (#396), iPhone only, until it's answered here or anywhere else.
/// 5. Metrics: metrics' [TodayMetricTiles] for today (the Mac shows only
///    what it has: no Apple Health there), then the app's own
///    [CalAiHealthCard], which on an iPhone explains how to get calories
///    from Cal AI through Apple Health until Health has some (#138). At
///    most one Health prompt shows: that card, or "Connect Apple Health"
///    under the tiles before Health has been asked
///    (`todayHealthPromptProvider`, `cal_ai_health_card.dart`). The tiles'
///    empty card follows screen 2's answer (`todayMetricsEmptyHintProvider`,
///    `onboarding.dart`).
/// 5b. The workout week, [TodayScreen.workouts] (#294), under the tiles and
///    above the food: workouts' `TodayWorkoutsCard`, iPhone only, shown
///    once there's a plan or a workout this week. While there's no plan, the
///    invite to plan it, [TodayScreen.workoutSetup] (#292), shows under the
///    food instead, until "Not now"; never both.
/// 6. Today's food, [TodayScreen.foodLog] (#202), right under the tiles:
///    the router puts food_log's `FoodTodayCard` there, the food logged in
///    Steady today, grouped by meal, under the day's protein, carbs and fat
///    from Apple Health ([macrosEatenOn], #232); nothing on the Mac.
/// 7. The coach nudge slot, [TodayScreen.coachNudge]: the app router puts
///    coach's `CoachNudgeCard` there, which offers the weekly check-in on
///    an iPhone from Friday to Sunday and renders nothing otherwise.
/// 8. The cravings feature's [CravingHomeSection], iPhone only (it renders
///    nothing on macOS).
/// 9. The announcement slot, [TodayScreen.announcement], floating above the
///    tab bar: the app router puts `AnnouncementBox` there, the tortoise
///    saying something new once (`announcements.dart`).
library;

import 'dart:async';

import 'package:account_presentation/account_presentation.dart';
import 'package:analytics/analytics.dart' show ReminderAnsweredFrom;
import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:coach_presentation/coach_presentation.dart';
import 'package:cravings_presentation/cravings_presentation.dart';
import 'package:flutter/rendering.dart' show RenderProxyBox;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_log_presentation/food_log_presentation.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:reminder_presentation/reminder_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/cal_ai_health_card.dart';
import 'package:steady/daily_quote.dart';
import 'package:steady/health_nudge.dart';
import 'package:steady/onboarding.dart';
import 'package:steady/weekly_recap_pill.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:workouts_presentation/workouts_presentation.dart';

/// The Today screen. See the library comment for its sections.
///
/// "Today" comes from checkin's [checkInTodayProvider], the same day the
/// check-in and cairn cards read, so every card agrees on it, and tests pin
/// it through `checkInClockProvider`. It moves to the new day at local
/// midnight and on returning to the foreground (the app root calls
/// `refreshToday`, see `main.dart`), so a screen left open overnight shows
/// the new date and its date-keyed cards re-key on it.
///
/// **Scrolls under the tab bar.** The shell raises the bottom padding to
/// clear its floating bar (`AppShell`); this screen pads its scroll content
/// by `MediaQuery.paddingOf(context).bottom` rather than wrapping itself in
/// a bottom `SafeArea`, so the cards scroll under the bar's blur and still
/// stop clear of it.
///
/// Built from `shadcn_flutter` and `ui_kit` widgets only.
class TodayScreen extends ConsumerWidget {
  /// Creates the Today screen.
  const TodayScreen({
    required this.onSettingsRequested,
    required this.onOpenAccountSettings,
    required this.onCravingRequested,
    required this.onConnectHealthRequested,
    this.onLogWeightRequested,
    this.onOpenMetric,
    this.onShareWeekRequested,
    this.coachNudge,
    this.announcement,
    this.foodLog,
    this.workoutSetup,
    this.workouts,
    this.notifications,
    this.weeklyRecap,
    this.onCheckInCompleted,
    super.key,
  });

  /// Called when the header's gear is tapped.
  final void Function() onSettingsRequested;

  /// Called when the iCloud banner's "Open Settings" is tapped.
  final void Function() onOpenAccountSettings;

  /// Called when the cravings section's "Having a craving?" is tapped.
  final void Function() onCravingRequested;

  /// Called when "Connect Apple Health", under the metric tiles, is tapped.
  /// Offered only while Health's permission sheet hasn't been shown and the
  /// Cal AI card isn't showing (`todayHealthPromptProvider`).
  final void Function() onConnectHealthRequested;

  /// Called when "Log weight" is tapped, or `null` for no such button. It's
  /// on Today every day where Health is bound (the iPhone): on the weight
  /// card, or on a card of its own when there's no reading to show.
  final void Function()? onLogWeightRequested;

  /// Called when a metric tile is tapped (#345), or `null` for tiles that
  /// aren't buttons. The router opens that metric's week and month.
  final void Function(MetricKind metric)? onOpenMetric;

  /// Called with today when the week card's Share is tapped, or `null` for
  /// no Share button. The router opens the Story share card
  /// (`story_share.dart`).
  final void Function(DateTime day)? onShareWeekRequested;

  /// Today's food (#202), below the metric tiles, for the day shown, or
  /// `null` for none. The router passes food_log's `FoodTodayCard`, which
  /// renders nothing where food logging isn't bound (the Mac).
  final Widget Function(DateTime day)? foodLog;

  /// The invite to plan the workout week (#292), under Today's food, or
  /// `null` for none. Shown only while there's no plan and it wasn't
  /// answered "Not now"; [workouts]' card is left out meanwhile.
  final Widget? workoutSetup;

  /// The workout week's card (#294), under the metric tiles and above the
  /// food, for the day shown, or `null` for none. The router passes
  /// workouts' `TodayWorkoutsCard`, which renders nothing where the workout
  /// week isn't bound (the Mac) and until there's a plan or a workout this
  /// week.
  final Widget Function(DateTime day)? workouts;

  /// Tonight's check-in was saved, whatever the answer.
  final VoidCallback? onCheckInCompleted;

  /// The bell to the notification center (#480), beside the header's gear,
  /// or `null` for none. The router passes `NotificationBell`, which renders
  /// nothing on the Mac.
  final Widget? notifications;

  /// The way into last week's recap (#456), below the cairn in the week card,
  /// or `null` for none. The router passes [WeeklyRecapPill]; it's left out
  /// except on Friday and Saturday, with a last week to show.
  final Widget? weeklyRecap;

  /// The coach nudge card, below the metrics, or `null` for none. The
  /// router passes coach's `CoachNudgeCard`, which sizes to nothing when
  /// there's no nudge (and always on the Mac).
  final Widget? coachNudge;

  /// An announcement, floating above the tab bar, or `null` for none. The
  /// router passes `AnnouncementBox`, which sizes to nothing when there's
  /// nothing to say (and always on the Mac).
  final Widget? announcement;

  /// Keeps the cards phone-width on a wide macOS window.
  static const double maxWidth = 480;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Rebuilds when the day rolls over (see the class comment); the
    // greeting reads the clock's time on each build.
    final today = ref.watch(checkInTodayProvider);
    final now = ref.read(checkInClockProvider)();
    final dailyQuote = quoteFor(today);
    final padding = MediaQuery.paddingOf(context);
    // The same 30-day Health read the metric tiles share; empty on the Mac
    // and while it loads or fails.
    final window = healthHistoryWindow(today);
    final health =
        ref.watch(healthDayTotalsProvider(window.start, window.end)).value ??
        const <DateTime, HealthDayTotals>{};
    // The cairn applies the calories-eaten rule (#199): other apps' Health
    // total wins over an import, and the food logged in Steady adds to it.
    final healthCaloriesEaten = {
      for (final MapEntry(key: day, value: totals) in health.entries)
        day: ?totals.caloriesEatenOther,
    };
    final steadyCaloriesEaten = {
      for (final MapEntry(key: day, value: totals) in health.entries)
        day: ?totals.caloriesEatenSteady,
    };
    final offerHealth =
        ref.watch(todayHealthPromptProvider(today)) ==
        TodayHealthPrompt.connectHealth;
    final emptyHint = ref.watch(todayMetricsEmptyHintProvider);
    // The promise editor and the card below offer the reminder only to
    // someone who was never asked: off stays off (#396).
    final offerReminder = reminderNeverAnswered(ref);
    final showReminderOffer = reminderOfferShows(ref);
    final canLogWeight = ref.watch(metricsHealthKitRepositoryProvider) != null;
    // The workouts card and the invite to plan the week never show
    // together: with no plan the invite comes first (until "Not now"), and
    // the card shows once there's a plan, or a workout this week after the
    // invite was put off.
    final offerWorkoutSetup =
        workoutSetup != null && ref.watch(workoutSetupOfferedProvider);
    final showWorkouts =
        !offerWorkoutSetup && ref.watch(todayWorkoutsVisibleProvider(today));
    // The other optional cards are left out of the column when they'd show
    // nothing, so its 12 px spacing never leaves a blank gap. Each check is
    // the one its card uses, given the arguments the router passes it.
    final showFood =
        foodLog != null &&
        foodTodayCardShows(
          ref,
          day: today,
          compact: ref.watch(todayFoodCardCompactProvider),
          // The router gives the card no Log food button (#229).
          hasLogFood: false,
          macrosEaten: macrosEatenOn(today, health),
        );
    final healthPrompt = ref.watch(todayHealthPromptProvider(today));
    final showCalAi = healthPrompt == TodayHealthPrompt.calAiCard;
    final showHealthNudge = healthPrompt == TodayHealthPrompt.reconnectHealth;
    final showRecap = weeklyRecap != null && weeklyRecapPillShows(ref);
    final showCoachNudge = coachNudge != null && coachNudgeShows(ref);

    return Scaffold(
      child: Stack(
        children: [
          // The Pass 02 screen's teal glow, top left.
          Positioned(
            left: -90,
            top: -160,
            width: 440,
            height: 380,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      context.steadyColors.accentTealTint(0.20),
                      context.steadyColors.accentTealTint(0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _AnnouncementInset(
            announcement: announcement,
            bottom: padding.bottom,
            // Pads the scroll by the floating announcement's height, so the
            // last cards can scroll clear of it.
            builder: (extraBottom) => SingleChildScrollView(
              key: const Key('todayScroll'),
              padding: EdgeInsets.only(
                top: padding.top + 16,
                bottom: padding.bottom + extraBottom,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: maxWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Header(
                        now: now,
                        notifications: notifications,
                        onSettingsRequested: onSettingsRequested,
                      ),
                      // Carries its own padding; takes no space when hidden.
                      ICloudSyncBanner(onOpenSettings: onOpenAccountSettings),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 12,
                          children: [
                            TodayWeekCard(
                              date: today,
                              greeting: greetingFor(now),
                              quote: dailyQuote.text,
                              quoteAuthor: dailyQuote.author,
                              signOff: checkInSignOff,
                              liveCaloriesEaten: healthCaloriesEaten,
                              addedCaloriesEaten: steadyCaloriesEaten,
                              recap: showRecap ? weeklyRecap : null,
                              onCheckInCompleted: onCheckInCompleted,
                              offerPromiseReminder: offerReminder,
                              onPromiseReminderRequested: () => unawaited(
                                ref
                                    .read(
                                      reminderSettingsControllerProvider
                                          .notifier,
                                    )
                                    .turnOnCheckInReminder(
                                      from: ReminderAnsweredFrom.promise,
                                    ),
                              ),
                              // Last week's card ends on its Thursday.
                              onShareLastWeek: switch (onShareWeekRequested) {
                                final share? => () {
                                  final week = weekCardStart(today);
                                  share(
                                    DateTime(
                                      week.year,
                                      week.month,
                                      week.day - 1,
                                    ),
                                  );
                                },
                                null => null,
                              },
                              onShare: switch (onShareWeekRequested) {
                                final share? => () => share(today),
                                null => null,
                              },
                            ),
                            // Once, for people onboarding never asked.
                            if (showReminderOffer) const ReminderOfferCard(),
                            TodayMetricTiles(
                              date: today,
                              onConnectHealth: offerHealth
                                  ? onConnectHealthRequested
                                  : null,
                              // Only where a weight can be saved to Health:
                              // never on the Mac.
                              onLogWeight: canLogWeight
                                  ? onLogWeightRequested
                                  : null,
                              onOpenMetric: onOpenMetric,
                              emptyHint: emptyHint,
                            ),
                            // Left out of the column (so its spacing goes
                            // too) on the Mac, and with no plan and no
                            // workout this week.
                            if (workouts case final slot? when showWorkouts)
                              slot(today),
                            // Left out on the Mac, and for the compact
                            // card with nothing to show.
                            if (showFood) foodLog!(today),
                            // The invite, in place of the workouts card above
                            // (never both). Left out while it shows nothing,
                            // so the column's spacing leaves no blank gap.
                            if (offerWorkoutSetup) workoutSetup!,
                            // Left out on the Mac, and once Health has
                            // calories eaten.
                            if (showCalAi) CalAiHealthCard(date: today),
                            // Left out unless Health was asked and nothing
                            // came back for a week (#342).
                            if (showHealthNudge) HealthNudgeCard(date: today),
                            // Left out on the Mac, and unless the weekly
                            // check-in is ready.
                            if (showCoachNudge) coachNudge!,
                          ],
                        ),
                      ),
                      // Carries its own padding; nothing on macOS.
                      CravingHomeSection(
                        onCravingRequested: onCravingRequested,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Today's scroll view with [announcement] floating just above the tab bar
/// (which the shell keeps clear of through the bottom padding, [bottom]).
/// While the announcement takes space, [builder] gets its height plus a
/// gap, to pad the scroll by; `0` when there's none or it renders nothing.
class _AnnouncementInset extends StatefulWidget {
  const _AnnouncementInset({
    required this.announcement,
    required this.bottom,
    required this.builder,
  });

  final Widget? announcement;
  final double bottom;
  final Widget Function(double extraBottom) builder;

  @override
  State<_AnnouncementInset> createState() => _AnnouncementInsetState();
}

class _AnnouncementInsetState extends State<_AnnouncementInset> {
  static const double _gap = 12;
  double _height = 0;

  void _onHeight(double height) {
    if (mounted && height != _height) setState(() => _height = height);
  }

  @override
  Widget build(BuildContext context) {
    final announcement = widget.announcement;
    final extra = announcement == null || _height == 0 ? 0.0 : _height + _gap;
    return Stack(
      // The scroll view fills the screen even when the cards don't.
      fit: StackFit.expand,
      children: [
        widget.builder(extra),
        if (announcement != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: widget.bottom + _gap,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: TodayScreen.maxWidth,
                ),
                child: _ReportHeight(onHeight: _onHeight, child: announcement),
              ),
            ),
          ),
      ],
    );
  }
}

/// Reports its child's laid-out height after each frame it changes.
class _ReportHeight extends SingleChildRenderObjectWidget {
  const _ReportHeight({required this.onHeight, super.child});

  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderReportHeight(onHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderReportHeight renderObject,
  ) => renderObject.onHeight = onHeight;
}

class _RenderReportHeight extends RenderProxyBox {
  _RenderReportHeight(this.onHeight);

  ValueChanged<double> onHeight;
  double? _reported;

  @override
  void performLayout() {
    super.performLayout();
    final height = size.height;
    if (height == _reported) return;
    _reported = height;
    WidgetsBinding.instance.addPostFrameCallback((_) => onHeight(height));
  }
}

/// The artboard's header: the date in teal over the greeting, and the round
/// glass bell and gear that open the notification center and Settings.
class _Header extends StatelessWidget {
  const _Header({
    required this.now,
    required this.notifications,
    required this.onSettingsRequested,
  });

  final DateTime now;
  final Widget? notifications;
  final void Function() onSettingsRequested;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 0, 18, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  todayDateLine(now),
                  key: const Key('todayDate'),
                  style: _dateStyle(context),
                ),
              ],
            ),
          ),
          ?notifications,
          GlassIconButton(
            key: const Key('settingsButton_header'),
            icon: LucideIcons.settings,
            semanticLabel: 'Settings',
            onPressed: onSettingsRequested,
          ),
        ],
      ),
    );
  }

  /// The artboard's date line: 13px, medium, in the lighter teal.
  static TextStyle _dateStyle(BuildContext context) => TextStyle(
    fontFamily: SteadyType.fontFamily,
    fontFamilyFallback: SteadyType.fontFamilyFallback,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: context.steadyColors.accentTealHover,
  );
}

/// [day]'s protein, carbs and fat eaten, from Apple Health's [health]
/// totals (keyed by local midnight, as `healthDayTotalsProvider` gives
/// them): Steady's own entries plus every other app's, as calories eaten
/// counts both (#232). `null` while Health is unread ([health] `null`) or
/// the day has none of the three. Shown on Today's food card; never
/// compared against anything.
({double? protein, double? carbs, double? fat})? macrosEatenOn(
  DateTime day,
  Map<DateTime, HealthDayTotals>? health,
) {
  final totals = health?[DateTime(day.year, day.month, day.day)];
  if (totals == null) return null;
  final macros = (
    protein: totals.proteinGrams,
    carbs: totals.carbsGrams,
    fat: totals.fatGrams,
  );
  return macros.protein == null && macros.carbs == null && macros.fat == null
      ? null
      : macros;
}

/// The header's greeting for the time of day at [now]: "Good morning"
/// from 05:00, "Good afternoon" from 12:00, "Good evening" from 17:00 (and
/// through the night, until 05:00).
String greetingFor(DateTime now) => switch (now.hour) {
  >= 5 && < 12 => 'Good morning',
  >= 12 && < 17 => 'Good afternoon',
  _ => 'Good evening',
};

/// The header's date line, e.g. "Thursday, Oct 22".
String todayDateLine(DateTime now) =>
    '${_weekdays[now.weekday - 1]}, ${_months[now.month - 1]} ${now.day}';

const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
