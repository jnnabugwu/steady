/// The Story share card: Today's week as an Instagram-Story-sized picture
/// (1080×1920), handed to the system share sheet, where Instagram (Stories
/// and feed), Messages and Photos all are. Opened from the Share button on
/// Today's week card.
///
/// It composes cards the features already own (CLAUDE.md §2–3), so it lives
/// in the app layer, like the Today screen: checkin's [CairnWeekSummary],
/// metrics' tile row ([todayMetricTileRow]) and [WeeklyWeightCard].
///
/// **What's on it is the person's choice, each time.** The check-ins always
/// are. Calories eaten, burned and steps (Apple Health), and the week's
/// weight change are switches, **on by default** (Jordan's call, 2026-12-08:
/// the card is made to post), unlike the check-in screen's opt-in week card
/// ("A Story share card, with the week's weight change",
/// `docs/technical_decisions.md`). Weight is only ever a percentage, from
/// the real weigh-ins ([weeklyWeightChange]), never pounds or kilograms.
/// The week's promise has a switch too, on like the rest (#405): the preview
/// shows it before anything is shared. Nothing is stored or sent by Steady:
/// the picture is rendered, handed to the share sheet and dropped (App Store
/// 5.1.3: a share the person makes themselves).
library;

import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:daily_metrics_domain/daily_metrics_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/story_video.dart';
import 'package:steady/weekly_recap_page.dart' show recapDays;
import 'package:ui_kit/ui_kit.dart';

/// Opens the Story share dialog for the week containing [day] (local
/// midnight): today, or last week's Thursday for "Share last week", which
/// makes the recap's picture ([StoryShareDialog]).
Future<void> showStoryShareDialog(
  BuildContext context, {
  required DateTime day,
  VoidCallback? onDanceWithCharles,
}) => showOverlay<void>(
  context,
  const DialogConfiguration(),
  builder: (_) => StoryShareDialog(
    day: DateTime(day.year, day.month, day.day),
    onDanceWithCharles: onDanceWithCharles,
  ),
).future;

/// The kind of app a Story went to, for usage events: one of
/// `storyShareApps` (`instagram`, `messages`, `photos`, `other`), from the
/// share sheet's name for it (on iOS the activity type, such as
/// `com.apple.UIKit.activity.Message` or Instagram's share extension,
/// `com.burbn.instagram.shareextension`). The raw name is never sent.
String storyShareApp(String? activity) {
  final name = activity?.toLowerCase() ?? '';
  if (name.contains('instagram')) return 'instagram';
  if (name.contains('activity.message') || name.contains('mobilesms')) {
    return 'messages';
  }
  if (name.contains('savetocameraroll')) return 'photos';
  return 'other';
}

/// The shared PNG's file name, e.g. `steady-story-2026-12-08.png`.
String storyCardFileName(DateTime day) {
  String two(int n) => n.toString().padLeft(2, '0');
  return 'steady-story-${day.year}-${two(day.month)}-${two(day.day)}.png';
}

/// The Story card's picture: [logicalSize] laid out, rendered at
/// [pixelRatio], so 1080×1920, Instagram's Story size.
///
/// Instagram draws its own controls over about the top and bottom 250 px of
/// a Story, so the content sits between them.
class StoryCard extends StatelessWidget {
  /// Creates the card.
  const StoryCard({
    required this.day,
    required this.week,
    required this.metrics,
    required this.liveCaloriesEaten,
    required this.addedCaloriesEaten,
    required this.weight,
    required this.showEaten,
    required this.showHealth,
    required this.showWeight,
    this.promised = false,
    this.promise,
    this.today,
    this.recap,
    this.dance,
    this.danceTime,
    super.key,
  });

  /// The card's size before scaling: an iPhone's width (390), so the cards
  /// lay out exactly as on Today, and Instagram's 9:16 Story shape.
  static const logicalSize = Size(390, 390 * 1920 / 1080);

  /// The render scale: [logicalSize] × 1080/390 = 1080×1920.
  static const double pixelRatio = 1080 / 390;

  /// The cards' width: Today's, inside its 18-point margins.
  static const double _contentWidth = 354;

  /// The last day on the card, at local midnight: today, or an earlier
  /// week's last day.
  final DateTime day;

  /// Today, when [day] isn't: an earlier week isn't called "This week".
  final DateTime? today;

  /// The recap's week, for last week's picture (#458): the tiles are that
  /// week's averages, with no bars. `null` for this week's card.
  final MetricPeriod? recap;

  /// Whether the week had a promise, so its days read as kept, not logged.
  final bool promised;

  /// The promise's own words above the week, or `null` to leave them off.
  final String? promise;

  /// The week's check-ins and stored calories eaten.
  final WeekCardData week;

  /// The card's days, ending on [day], stored rows merged with Apple Health
  /// (`mergeLiveHealth`), for the tiles.
  final List<DailyMetric> metrics;

  /// Other apps' calories eaten in Apple Health by day, which win over
  /// stored ones.
  final Map<DateTime, int> liveCaloriesEaten;

  /// The food logged in Steady by day (read back from Apple Health), added
  /// to the live or stored value (#199).
  final Map<DateTime, int> addedCaloriesEaten;

  /// The week's weight change, or `null` when it can't be shown.
  final WeightChangeKnown? weight;

  /// Whether calories eaten show (beside the stones, and the Eaten tile).
  final bool showEaten;

  /// Whether the burned and steps tiles show.
  final bool showHealth;

  /// Whether the weight card shows.
  final bool showWeight;

  /// The dance the tortoise does above the week (#316), or `null` for the
  /// still card, which has no tortoise on it.
  final TortoiseDance? dance;

  /// Where the dance is, 0 to 1 over one loop. The video render drives it;
  /// the preview loops it.
  final ValueListenable<double>? danceTime;

  @override
  Widget build(BuildContext context) =>
      SteadyAlwaysDark(child: Builder(builder: _card));

  Widget _card(BuildContext context) {
    final tiles = switch (recap) {
      final week? => RecapAverageTiles(
        week: week,
        days: metrics,
        kinds: [
          for (final kind in MetricKind.values)
            if (kind == MetricKind.eaten ? showEaten : showHealth) kind,
        ],
      ),
      null => todayMetricTileRow(
        day,
        metrics,
        eaten: showEaten,
        health: showHealth,
        keepSlots: false,
      ),
    };
    final weight = showWeight ? this.weight : null;
    return SizedBox.fromSize(
      size: logicalSize,
      child: ColoredBox(
        color: context.steadyColors.bgScreen,
        child: Padding(
          // About 250 and 230 px once scaled: clear of Instagram's own
          // controls at the top and bottom of a Story.
          padding: const EdgeInsets.fromLTRB(18, 90, 18, 83),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // A week that runs taller (a long eyebrow, a large legend)
              // scales down rather than running into the footer.
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: _contentWidth,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 10,
                        children: [
                          if (dance case final dance?)
                            if (danceTime case final time?)
                              // He stands on top of the week, a little
                              // overlapping its edge (#316).
                              Transform.translate(
                                offset: const Offset(0, 24),
                                child: Align(
                                  // Over the cairn, left of the week's text.
                                  alignment: const Alignment(-0.42, 0),
                                  child: ValueListenableBuilder<double>(
                                    valueListenable: time,
                                    builder: (_, t, _) => PosedTortoise(
                                      pose: tortoiseDanceAt(dance, t),
                                      size: 150,
                                    ),
                                  ),
                                ),
                              ),
                          GlassCard(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 16,
                            ),
                            child: _WithPromise(
                              promise: promise,
                              child: CairnWeekSummary(
                                data: week,
                                today: today ?? day,
                                day: day,
                                promised: promised,
                                liveCaloriesEaten: liveCaloriesEaten,
                                addedCaloriesEaten: addedCaloriesEaten,
                                showCalories: showEaten,
                              ),
                            ),
                          ),
                          ?tiles,
                          if (weight != null) WeeklyWeightCard(change: weight),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Just the word: the tortoise is on the week's cairn (#316), so
              // there's one of him on the card.
              Center(
                child: Text(
                  'Steady',
                  style: TextStyle(
                    fontFamilyFallback: SteadyType.fontFamilyFallback,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: context.steadyColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The week, under the person's own promise unless they switched it off.
class _WithPromise extends StatelessWidget {
  const _WithPromise({required this.promise, required this.child});

  final String? promise;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final words = promise;
    if (words == null) return child;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('My promise'.toUpperCase(), style: context.steadyType.eyebrow),
        const SizedBox(height: 2),
        Text(
          words,
          key: const Key('storyPromise'),
          style: context.steadyType.cardTitle,
        ),
        const SizedBox(height: 14),
        child,
      ],
    );
  }
}

/// Previews the [StoryCard] for [day]'s week and shares it.
///
/// Its switches (calories eaten, burned and steps, weight change) start on
/// and show only when there's something to put on the card; weight's is
/// disabled, with the reason, without a weigh-in from about a week ago. The
/// preview is the very boundary that gets rendered, so what's shared is
/// what's shown. A failed week read shows the [Failure] and disables Share.
///
/// **Last week's picture is the recap's** (#458), wherever it's opened from:
/// a [day] before this week gets the recap's averages ([recapDays],
/// [averageOver]) and the change between the recap's weigh-ins
/// ([recapWeightChange]), so the two can't disagree.
class StoryShareDialog extends ConsumerStatefulWidget {
  /// Creates the dialog for [day], at local midnight.
  const StoryShareDialog({
    required this.day,
    this.onDanceWithCharles,
    super.key,
  });

  /// The last day to show, at local midnight: today, or an earlier week's
  /// last day.
  final DateTime day;

  /// "Dance with Charles": the dialog closes first. `null` where there's no
  /// filming.
  final VoidCallback? onDanceWithCharles;

  @override
  ConsumerState<StoryShareDialog> createState() => _StoryShareDialogState();
}

class _StoryShareDialogState extends ConsumerState<StoryShareDialog>
    with SingleTickerProviderStateMixin {
  /// The preview's width; the card is scaled into it.
  static const _previewWidth = 180.0;

  /// The dialog's width.
  static const _dialogWidth = 288.0;

  static Color _barrierColor(BuildContext context) =>
      context.steadyColors.scrim;

  final GlobalKey _cardKey = GlobalKey();
  final GlobalKey _shareButtonKey = GlobalKey();

  // Pure local UI state (CLAUDE.md §4): never a domain event.
  bool _eaten = true;
  bool _health = true;
  bool _weight = true;

  bool _promise = true;
  bool _sharing = false;
  // The shimmy is the default, so the dance shows on a first open; Still is
  // one tap away.
  TortoiseDance? _dance = TortoiseDance.shimmy;
  double? _videoProgress;
  final ValueNotifier<double> _danceTime = ValueNotifier(0);
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: storyVideoSeconds),
  )..addListener(() => _danceTime.value = _loop.value);

  @override
  void dispose() {
    _loop.dispose();
    _danceTime.dispose();
    super.dispose();
  }

  static String _loadError(Object error, {required bool lastWeek}) {
    final what = "Couldn't load ${lastWeek ? 'last' : 'this'} week";
    return error is Failure ? '$what: ${error.message}' : '$what.';
  }

  /// Whether [StoryShareDialog.day] is in a week before [today]'s.
  bool _isLastWeek(DateTime today) => widget.day.isBefore(weekCardStart(today));

  /// The dance that applies: none with Reduce Motion on or where there's no
  /// video encoder (the Mac).
  TortoiseDance? _effectiveDance() {
    if (ref.read(storyVideoEncoderProvider) == null) return null;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return null;
    return _dance;
  }

  Failure? _shareFailure;

  /// Still, or one of the three dances: the same whatever the week was.
  Widget _danceRow() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 6,
    children: [
      Text('Dance'.toUpperCase(), style: context.steadyType.eyebrow),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final (dance, label) in [
            (null, 'Still'),
            (TortoiseDance.twoStep, 'Two-step'),
            (TortoiseDance.hop, 'Hop'),
            (TortoiseDance.shimmy, 'Shimmy'),
          ])
            Semantics(
              button: true,
              selected: _dance == dance,
              label: label,
              child: GestureDetector(
                key: Key('storyDance_${storyDanceLabel(dance)}'),
                behavior: HitTestBehavior.opaque,
                onTap: _sharing ? null : () => setState(() => _dance = dance),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(SteadyRadii.tile),
                    color: _dance == dance
                        ? context.steadyColors.accentTealTint(0.25)
                        : null,
                    border: Border.all(
                      color: _dance == dance
                          ? context.steadyColors.accentTeal
                          : context.steadyColors.overlayTint(0.2),
                    ),
                  ),
                  child: Text(label, style: context.steadyType.body),
                ),
              ),
            ),
        ],
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final day = widget.day;
    final today = ref.watch(checkInTodayProvider);
    final lastWeek = _isLastWeek(today);
    final week = ref.watch(weekCardControllerProvider(weekCardStart(day)));
    final promise = ref.watch(weekPromiseProvider(weekCardStart(day)));
    final stored = lastWeek ? null : ref.watch(todayMetricsProvider(day));
    // The recap's window: its weight may end after last week does.
    final window = healthHistoryWindow(lastWeek ? today : day);
    // `.value` is null while loading and on error: the card shows without
    // Health rather than waiting on, or failing with, it.
    final health =
        ref.watch(healthDayTotalsProvider(window.start, window.end)).value ??
        const <DateTime, HealthDayTotals>{};
    final metrics = switch ((lastWeek, week.value)) {
      (true, final stack?) => recapDays(stack, health),
      _ => mergeLiveHealth(stored?.value ?? const [], health),
    };
    final liveEaten = {
      for (final MapEntry(key: d, value: totals) in health.entries)
        d: ?totals.caloriesEatenOther,
    };
    final addedEaten = {
      for (final MapEntry(key: d, value: totals) in health.entries)
        d: ?totals.caloriesEatenSteady,
    };
    final weekDays = {for (final d in todayMetricsDates(day)) d};
    bool any(bool Function(DailyMetric) has) => metrics.any(
      (m) =>
          weekDays.contains(DateTime(m.date.year, m.date.month, m.date.day)) &&
          has(m),
    );
    final hasEaten =
        any((m) => m.caloriesEaten != null) ||
        (week.value?.days.any((d) => d.caloriesEaten != null) ?? false);
    final hasHealth = any(
      (m) =>
          m.steps != null ||
          m.caloriesBurnedActive != null ||
          m.caloriesBurnedBasal != null,
    );
    final hasWeight = health.values.any((d) => d.weightKg != null);
    final change = lastWeek
        ? recapWeightChange(weightReadings(health), today)
        : weeklyWeightChange(health, day);
    final weight = change is WeightChangeKnown ? change : null;
    final loaded =
        week is AsyncData<WeekCardData> && (stored?.hasValue ?? true);
    final dance = _effectiveDance();
    _syncLoop(playing: dance != null && !_sharing);
    final canDance =
        ref.watch(storyVideoEncoderProvider) != null &&
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

    return ModalBackdrop(
      theme: ModalBackdropTheme(
        borderRadius: BorderRadius.circular(SteadyRadii.card),
        barrierColor: _barrierColor(context),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.steadyColors.bgCard,
          borderRadius: BorderRadius.circular(SteadyRadii.card),
        ),
        child: GlassCard(
          child: SizedBox(
            width: _dialogWidth,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 14,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(
                        'Story'.toUpperCase(),
                        style: context.steadyType.eyebrow,
                      ),
                      Text(
                        lastWeek ? 'Share last week' : 'Share your week',
                        style: context.steadyType.cardTitle,
                      ),
                      Text(
                        "A Story-sized picture. You choose what's on it.",
                        style: context.steadyType.body,
                      ),
                    ],
                  ),
                  ...[
                    if (widget.onDanceWithCharles case final dance?)
                      OutlineButton(
                        key: const Key('storyDanceWithCharles'),
                        onPressed: _sharing
                            ? null
                            : () {
                                unawaited(closeOverlay<void>(context));
                                dance();
                              },
                        child: const Text('Dance with Charles'),
                      ),
                    Center(
                      child: SizedBox(
                        width: _previewWidth,
                        height:
                            _previewWidth *
                            StoryCard.logicalSize.height /
                            StoryCard.logicalSize.width,
                        child: SteadyLoading(
                          loading: !loaded && !week.hasError,
                          label: lastWeek
                              ? 'Loading last week'
                              : 'Loading your week',
                          skeleton: const SteadySkeleton.box(),
                          child: switch (week) {
                            AsyncError(:final error) => Center(
                              child: Text(
                                _loadError(error, lastWeek: lastWeek),
                                textAlign: TextAlign.center,
                                style: context.steadyType.body,
                              ),
                            ),
                            AsyncValue(:final value?) when loaded => ClipRRect(
                              borderRadius: BorderRadius.circular(
                                SteadyRadii.tile,
                              ),
                              child: FittedBox(
                                child: RepaintBoundary(
                                  key: _cardKey,
                                  child: StoryCard(
                                    key: const Key('storyCard'),
                                    day: day,
                                    today: today,
                                    recap: lastWeek ? recapWeek(today) : null,
                                    promised: promise != null,
                                    promise: _promise ? promise?.text : null,
                                    week: value,
                                    metrics: metrics,
                                    liveCaloriesEaten: liveEaten,
                                    addedCaloriesEaten: addedEaten,
                                    weight: weight,
                                    showEaten: _eaten,
                                    showHealth: _health,
                                    showWeight: _weight,
                                    dance: dance,
                                    danceTime: _danceTime,
                                  ),
                                ),
                              ),
                            ),
                            _ => null,
                          },
                        ),
                      ),
                    ),
                    if (canDance) _danceRow(),
                    if (promise != null)
                      _switch(
                        key: 'storyPromiseSwitch',
                        label: 'My promise',
                        hint: 'Your own words, on the picture',
                        value: _promise,
                        onChanged: loaded
                            ? (v) => setState(() => _promise = v)
                            : null,
                      ),
                    if (hasEaten)
                      _switch(
                        key: 'storyEatenSwitch',
                        label: 'Calories eaten',
                        value: _eaten,
                        onChanged: loaded
                            ? (v) => setState(() => _eaten = v)
                            : null,
                      ),
                    if (hasHealth)
                      _switch(
                        key: 'storyHealthSwitch',
                        label: 'Burned and steps',
                        value: _health,
                        onChanged: loaded
                            ? (v) => setState(() => _health = v)
                            : null,
                      ),
                    if (hasWeight)
                      _switch(
                        key: 'storyWeightSwitch',
                        label: 'Weight change',
                        hint: weight != null
                            ? '% change only, never your weight'
                            : lastWeek
                            ? 'Needs an earlier weigh-in to compare with'
                            : 'Needs a weigh-in from about a week ago',
                        value: _weight && weight != null,
                        onChanged: loaded && weight != null
                            ? (v) => setState(() => _weight = v)
                            : null,
                      ),
                    if (_shareFailure case final failure?)
                      Text(
                        "Couldn't share: ${failure.message}",
                        style: context.steadyType.body,
                      ),
                    Row(
                      spacing: 8,
                      children: [
                        OutlineButton(
                          key: const Key('storyCancelButton'),
                          onPressed: _sharing
                              ? null
                              : () => unawaited(closeOverlay<void>(context)),
                          child: const Text('Cancel'),
                        ),
                        Expanded(
                          child: KeyedSubtree(
                            key: _shareButtonKey,
                            child: PrimaryButton(
                              key: const Key('storyShareButton'),
                              onPressed: loaded && !_sharing
                                  ? () => unawaited(
                                      _share(
                                        eaten: hasEaten,
                                        health: hasHealth,
                                        weight: weight != null,
                                        promise: promise != null,
                                        dance: dance,
                                      ),
                                    )
                                  : null,
                              alignment: Alignment.center,
                              child: Text(switch (_videoProgress) {
                                final done? =>
                                  'Making your video… ${(done * 100).round()}%',
                                null => _sharing ? 'Sharing…' : 'Share',
                              }),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Plays or stops the preview's loop. Never during a share: the render
  /// drives the dance then.
  void _syncLoop({required bool playing}) {
    if (playing == _loop.isAnimating) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (playing) {
        _loop.repeat();
      } else {
        _loop.stop();
      }
    });
  }

  Widget _switch({
    required String key,
    required String label,
    required bool value,
    required ValueChanged<bool>? onChanged,
    String? hint,
  }) => Switch(
    key: Key(key),
    value: value,
    onChanged: _sharing ? null : onChanged,
    trailing: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: context.steadyType.body),
        if (hint != null)
          Text(
            hint,
            style: context.steadyType.body.copyWith(
              fontSize: 12,
              color: context.steadyColors.textMuted,
            ),
          ),
      ],
    ),
  );

  /// Renders and shares the card. [eaten], [health], [weight] and [promise] say
  /// whether there's anything of each to show, so `story_shared` records
  /// what was on the picture, not only which switches were on.
  Future<void> _share({
    required bool eaten,
    required bool health,
    required bool weight,
    required bool promise,
    TortoiseDance? dance,
  }) async {
    final origin = _globalRect(_shareButtonKey);
    final analytics = ref.read(analyticsProvider);
    final sharer = ref.read(weekCardSharerProvider);
    final lastWeek = _isLastWeek(ref.read(checkInTodayProvider));
    final shown = (
      eaten: _eaten && eaten,
      health: _health && health,
      weight: _weight && weight,
      promise: _promise && promise,
    );
    setState(() {
      _sharing = true;
      _shareFailure = null;
    });
    final ResultFuture<ShareOutcome> shareResult;
    if (dance == null) {
      // The PNG lives only in this call: rendered, handed to the share
      // sheet, then dropped.
      final rendered = await renderWeekCardPng(
        _cardKey,
        pixelRatio: StoryCard.pixelRatio,
      );
      if (!mounted) return;
      shareResult = switch (rendered) {
        Ok(value: final png) => sharer(
          png: png,
          fileName: storyCardFileName(widget.day),
          origin: origin,
        ),
        Err(:final failure) => Future.value(Err<ShareOutcome>(failure)),
      };
    } else {
      shareResult = _shareVideo(origin);
    }
    final result = await shareResult;
    if (!mounted) return;
    switch (result) {
      case Ok(value: final outcome):
        analytics.record(
          AnalyticsEvent.storyShared(
            outcome: switch (outcome.status) {
              ShareStatus.shared => 'shared',
              ShareStatus.dismissed => 'cancelled',
              ShareStatus.unknown => 'unknown',
            },
            app: outcome.status == ShareStatus.shared
                ? storyShareApp(outcome.app)
                : null,
            eaten: shown.eaten,
            health: shown.health,
            weight: shown.weight,
            promise: shown.promise,
            dance: storyDanceLabel(dance),
            week: lastWeek ? 'last' : 'this',
          ),
        );
        if (outcome.status == ShareStatus.dismissed) {
          // Closed the share sheet without picking anything: the dialog
          // stays, to change a switch or try again.
          setState(() => _sharing = false);
        } else {
          await closeOverlay<void>(context);
        }
      case Err(:final failure):
        setState(() {
          _sharing = false;
          _shareFailure = failure;
        });
    }
  }

  /// Renders the dance frame by frame, encodes it on the phone, hands the
  /// MP4 to the share sheet and deletes it. Nothing is kept.
  ResultFuture<ShareOutcome> _shareVideo(Rect? origin) async {
    final encoder = ref.read(storyVideoEncoderProvider);
    final sharer = ref.read(storyVideoSharerProvider);
    if (encoder == null) {
      return const Err(UnknownFailure('Video is not available here.'));
    }
    setState(() => _videoProgress = 0);
    final video = await renderDanceVideo(
      encoder: encoder,
      boundaryKey: _cardKey,
      setTime: (t) => _danceTime.value = t,
      pixelRatio: StoryCard.pixelRatio,
      frames: ref.read(storyVideoFramesProvider),
      onProgress: (done) {
        if (mounted) setState(() => _videoProgress = done);
      },
    );
    if (mounted) setState(() => _videoProgress = null);
    switch (video) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final path):
        try {
          if (!mounted) return const Err(UnknownFailure('Closed.'));
          return await sharer(
            path: path,
            fileName: storyVideoFileName(widget.day),
            origin: origin,
          );
        } finally {
          await encoder.delete(path);
          await deleteVideoFile(path);
        }
    }
  }

  static Rect? _globalRect(GlobalKey key) {
    final box = key.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }
}
