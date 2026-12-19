import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:workouts_domain/workouts_domain.dart';
import 'package:workouts_presentation/src/providers.dart';
import 'package:workouts_presentation/src/workout_plan_editor.dart'
    show workoutNameMaxChars;
import 'package:workouts_presentation/src/workout_week_state.dart';
import 'package:workouts_presentation/src/workout_widgets.dart';
import 'package:workouts_presentation/src/workouts_controller.dart';

/// Every string "Log a workout" shows (#341). Calm and plain: no streaks,
/// no "behind", no "missed", and never a calorie.
abstract final class LogWorkoutCopy {
  /// The screen's title.
  static const title = 'Log a workout';

  /// Under the title: where it's kept.
  static const keptHere =
      'Kept on this iPhone. It isn’t added to Apple Health or Fitness.';

  /// Above the choices.
  static const whatHeading = 'What did you do?';

  /// The plan's items, as a group.
  static const fromPlan = 'Your plan';

  /// The activities from onboarding or About me.
  static const fromActivities = 'What you said you do';

  /// Types Health recorded recently.
  static const fromHealth = 'Recorded in Apple Health';

  /// The free-text choice.
  static const somethingElse = 'Something else';

  /// Its field's hint.
  static const somethingElsePlaceholder = 'A swim, a class, a hike…';

  /// The day.
  static const whenHeading = 'When';

  /// Today.
  static const today = 'Today';

  /// Yesterday.
  static const yesterday = 'Yesterday';

  /// Optional minutes.
  static const minutesLabel = 'Minutes (optional)';

  /// Its hint.
  static const minutesPlaceholder = '30';

  /// Minutes out of range.
  static const minutesInvalid = 'Minutes are 1 to 1440, or leave it blank.';

  /// The save button.
  static const save = 'Log workout';

  /// Health recorded one like it that day (#340's `alreadyRecorded`).
  static String alreadyRecorded(String what, {required bool today}) =>
      'Your watch already recorded $what ${today ? 'today' : 'yesterday'}. '
      'Log this one too only if it was a separate workout.';

  /// The line about Health and a watch (#342).
  static const healthLine =
      'Apple Watch, or an app that saves workouts to Apple Health, records '
      'them for you.';

  /// A save that didn't work.
  static String saveFailed(String message) => 'Something went wrong: $message';
}

/// Which kind of choice a logged workout came from, for the app's usage
/// event (#343): a label only, never the name.
enum LogWorkoutChoice {
  /// One of the plan's items.
  plan,

  /// One of the activities from About me (no plan).
  activity,

  /// A workout type Health recorded in the last 90 days.
  recorded,

  /// "Something else", named by the person.
  other,
}

/// What the app may record about a save (#343): the kind of [choice], and
/// whether the screen said Health had [alreadyRecorded] one like it.
@immutable
class LogWorkoutDetails {
  /// Creates the details.
  const LogWorkoutDetails({
    required this.choice,
    required this.alreadyRecorded,
  });

  /// Which kind of choice was picked.
  final LogWorkoutChoice choice;

  /// Whether "already recorded" was showing when it was saved.
  final bool alreadyRecorded;
}

/// One thing the person can pick: its name, and what it counts toward.
@immutable
class _Choice {
  const _Choice(
    this.key,
    this.name,
    this.kind, {
    this.planItemId,
    this.activityType,
  });

  final String key;
  final String name;
  final LogWorkoutChoice kind;
  final String? planItemId;
  final String? activityType;

  @override
  bool operator ==(Object other) => other is _Choice && other.key == key;

  @override
  int get hashCode => key.hashCode;
}

/// "Log a workout" (#341, tracking #344), from the + sheet: for anyone
/// without a watch, or without a plan. Picks what was done (the plan's
/// items; else [activities], from onboarding or About me; then the types
/// Health recorded in the last 90 days; then "Something else"), today or
/// yesterday, and optional minutes. **No calories** (#339).
///
/// Saves through `logWorkout` (WorkoutLogged), kept on this iPhone only.
/// When Health recorded one like it that day (`alreadyRecorded`), it says
/// so before saving, since both would count.
///
/// Callbacks only (CLAUDE.md §5): [onBack], and [onLogged] with the stored
/// workout and its [LogWorkoutDetails] (the app records the usage event,
/// closes the screen and shows the undo banner).
class LogWorkoutModule extends ConsumerStatefulWidget {
  /// Creates the screen.
  const LogWorkoutModule({
    required this.onBack,
    required this.onLogged,
    this.activities = const [],
    super.key,
  });

  /// Back to where it was opened from.
  final VoidCallback onBack;

  /// Called once the workout is stored.
  final void Function(LoggedWorkout workout, LogWorkoutDetails details)
  onLogged;

  /// The activities the person said they do (About me), shown when there's
  /// no plan. The app passes them: this feature never reads onboarding.
  final List<String> activities;

  @override
  ConsumerState<LogWorkoutModule> createState() => _LogWorkoutModuleState();
}

class _LogWorkoutModuleState extends ConsumerState<LogWorkoutModule> {
  _Choice? _picked;
  var _other = false;
  var _yesterday = false;
  var _saving = false;
  var _warningShown = false;
  Failure? _problem;
  final _otherName = TextEditingController();
  final _minutes = TextEditingController();

  @override
  void dispose() {
    _otherName.dispose();
    _minutes.dispose();
    super.dispose();
  }

  DateTime get _day {
    final now = ref.read(workoutsClockProvider)();
    return DateTime(now.year, now.month, now.day - (_yesterday ? 1 : 0));
  }

  /// `null` for blank, `-1` for anything that isn't 1 to 1440.
  int? get _minutesValue {
    final text = _minutes.text.trim();
    if (text.isEmpty) return null;
    final n = int.tryParse(text);
    return n != null && n >= 1 && n <= loggedWorkoutMaxMinutes ? n : -1;
  }

  String get _name => _other ? _otherName.text.trim() : _picked?.name ?? '';

  bool get _canSave => !_saving && _name.isNotEmpty && _minutesValue != -1;

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _problem = null;
    });
    final result = await ref
        .read(workoutsControllerProvider.notifier)
        .logWorkout(
          date: _day,
          name: _name,
          planItemId: _other ? null : _picked?.planItemId,
          activityType: _other ? null : _picked?.activityType,
          minutes: _minutesValue,
        );
    if (!mounted) return;
    switch (result) {
      case Ok(:final value):
        final details = LogWorkoutDetails(
          choice: _other
              ? LogWorkoutChoice.other
              : _picked?.kind ?? LogWorkoutChoice.other,
          alreadyRecorded: _warningShown,
        );
        setState(() => _saving = false);
        widget.onLogged(value, details);
      case Err(:final failure):
        setState(() {
          _saving = false;
          _problem = failure;
        });
    }
  }

  List<_Choice> _planChoices(WorkoutsData data) => [
    for (final i in data.plan.items)
      _Choice(
        'plan:${i.id}',
        i.name.trim(),
        LogWorkoutChoice.plan,
        planItemId: i.id,
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(workoutsControllerProvider);
    final stored = data.value;
    final types = ref.watch(recordedWorkoutTypesProvider).value ?? const [];
    final now = ref.read(workoutsClockProvider)();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final recorded = ref
        .watch(recordedWorkoutsProvider(yesterday, today))
        .value;

    final plan = stored == null ? const <_Choice>[] : _planChoices(stored);
    final planNames = {for (final c in plan) c.name.toLowerCase()};
    final activities = plan.isNotEmpty
        ? const <_Choice>[]
        : [
            for (final a in widget.activities)
              if (a.trim().isNotEmpty)
                _Choice('activity:$a', a.trim(), LogWorkoutChoice.activity),
          ];
    final shown = {
      ...planNames,
      for (final c in activities) c.name.toLowerCase(),
    };
    final fromHealth = [
      for (final t in types)
        if (!shown.contains(workoutTypeName(t.activityType).toLowerCase()) &&
            t.activityType != otherWorkoutType)
          _Choice(
            'type:${t.activityType}',
            workoutTypeName(t.activityType),
            LogWorkoutChoice.recorded,
            activityType: t.activityType,
          ),
    ];

    final match = switch ((recorded, stored, _picked)) {
      (final read?, final data?, final picked?) when !_other => alreadyRecorded(
        workouts: read.workouts,
        links: data.links,
        day: _day,
        planItemId: picked.planItemId,
        activityType: picked.activityType,
      ),
      _ => null,
    };
    _warningShown = match != null;

    Widget group(String heading, List<_Choice> choices) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(heading, style: _groupStyle),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in choices)
              WorkoutChip(
                key: Key('logWorkout-${c.key}'),
                label: c.name,
                selected: !_other && _picked == c,
                onPressed: _saving
                    ? null
                    : () => setState(() {
                        _picked = c;
                        _other = false;
                      }),
              ),
          ],
        ),
      ],
    );

    return WorkoutScreen(
      title: LogWorkoutCopy.title,
      onBack: _saving ? null : widget.onBack,
      screenKey: const Key('logWorkoutScreen'),
      children: [
        Text(
          LogWorkoutCopy.keptHere,
          style: SteadyType.body.copyWith(color: SteadyColors.textMuted),
        ),
        const SizedBox(height: 16),
        SteadyLoading(
          loading: data.isLoading || _saving,
          label: _saving ? 'Saving' : 'Loading your workouts',
          skeleton: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              SteadySkeleton.line(widthFactor: 0.5),
              SteadySkeleton.line(widthFactor: 0.7),
            ],
          ),
          child: stored == null && !data.hasError
              ? null
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 18,
                  children: [
                    const WorkoutEyebrow(LogWorkoutCopy.whatHeading),
                    if (plan.isNotEmpty) group(LogWorkoutCopy.fromPlan, plan),
                    if (activities.isNotEmpty)
                      group(LogWorkoutCopy.fromActivities, activities),
                    if (fromHealth.isNotEmpty)
                      group(LogWorkoutCopy.fromHealth, fromHealth),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        WorkoutChip(
                          key: const Key('logWorkout-other'),
                          label: LogWorkoutCopy.somethingElse,
                          selected: _other,
                          onPressed: _saving
                              ? null
                              : () => setState(() {
                                  _other = true;
                                  _picked = null;
                                }),
                        ),
                        if (_other)
                          TextField(
                            key: const Key('logWorkoutOtherName'),
                            controller: _otherName,
                            enabled: !_saving,
                            autofocus: true,
                            placeholder: const Text(
                              LogWorkoutCopy.somethingElsePlaceholder,
                            ),
                            inputFormatters: [
                              LengthLimitingTextInputFormatter(
                                workoutNameMaxChars,
                              ),
                            ],
                            textCapitalization: TextCapitalization.sentences,
                            onChanged: (_) => setState(() {}),
                          ),
                      ],
                    ),
                    const WorkoutEyebrow(LogWorkoutCopy.whenHeading),
                    Row(
                      spacing: 8,
                      children: [
                        WorkoutChip(
                          key: const Key('logWorkoutToday'),
                          label: LogWorkoutCopy.today,
                          selected: !_yesterday,
                          onPressed: _saving
                              ? null
                              : () => setState(() => _yesterday = false),
                        ),
                        WorkoutChip(
                          key: const Key('logWorkoutYesterday'),
                          label: LogWorkoutCopy.yesterday,
                          selected: _yesterday,
                          onPressed: _saving
                              ? null
                              : () => setState(() => _yesterday = true),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        Text(LogWorkoutCopy.minutesLabel, style: _groupStyle),
                        SizedBox(
                          width: 140,
                          child: TextField(
                            key: const Key('logWorkoutMinutes'),
                            controller: _minutes,
                            enabled: !_saving,
                            keyboardType: TextInputType.number,
                            placeholder: const Text(
                              LogWorkoutCopy.minutesPlaceholder,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(4),
                            ],
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        if (_minutesValue == -1)
                          const Text(
                            LogWorkoutCopy.minutesInvalid,
                            key: Key('logWorkoutMinutesInvalid'),
                            style: SteadyType.body,
                          ),
                      ],
                    ),
                    if (match != null)
                      Text(
                        LogWorkoutCopy.alreadyRecorded(
                          workoutTypeName(match.activityType).toLowerCase(),
                          today: !_yesterday,
                        ),
                        key: const Key('logWorkoutAlreadyRecorded'),
                        style: SteadyType.body.copyWith(
                          color: SteadyColors.textPrimary,
                        ),
                      ),
                    if (_problem case final failure?)
                      Text(
                        LogWorkoutCopy.saveFailed(failure.message),
                        key: const Key('logWorkoutSaveFailed'),
                        style: SteadyType.body,
                      ),
                    SizedBox(
                      height: 48,
                      child: PrimaryButton(
                        key: const Key('logWorkoutSave'),
                        onPressed: _canSave ? () => unawaited(_save()) : null,
                        child: const Text(LogWorkoutCopy.save),
                      ),
                    ),
                    Text(
                      LogWorkoutCopy.healthLine,
                      key: const Key('logWorkoutHealthLine'),
                      style: SteadyType.body.copyWith(
                        fontSize: 13,
                        color: SteadyColors.textMuted,
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// A group's small heading: muted body text, under the screen's eyebrows.
final TextStyle _groupStyle = SteadyType.body.copyWith(
  fontSize: 14,
  color: SteadyColors.textTertiary,
);
