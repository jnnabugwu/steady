import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:workouts_domain/workouts_domain.dart';
import 'package:workouts_presentation/src/providers.dart';
import 'package:workouts_presentation/src/workout_copy.dart';
import 'package:workouts_presentation/src/workout_plan_editor.dart'
    show workoutNameMaxChars;
import 'package:workouts_presentation/src/workout_types.dart';
import 'package:workouts_presentation/src/workout_week_state.dart';
import 'package:workouts_presentation/src/workout_widgets.dart';
import 'package:workouts_presentation/src/workouts_controller.dart';

/// What a logged workout was picked from (#343), for the usage event: a
/// label only, never its name.
enum LogWorkoutSource {
  /// One of the plan's items.
  plan,

  /// An activity from onboarding (offered when there's no plan).
  activity,

  /// A workout type Apple Health recorded in the last 90 days.
  recorded,

  /// "Something else": the person's own words, or Apple's list.
  other,
}

/// One thing the person can say they did: [name], and what it counts toward.
@immutable
class _Choice {
  const _Choice(this.name, this.source, {this.planItemId, this.activityType});

  final String name;
  final LogWorkoutSource source;
  final String? planItemId;
  final String? activityType;

  @override
  bool operator ==(Object other) =>
      other is _Choice &&
      other.name == name &&
      other.source == source &&
      other.planItemId == planItemId &&
      other.activityType == activityType;

  @override
  int get hashCode => Object.hash(name, source, planItemId, activityType);
}

/// The two days a workout can be logged for.
enum _LogDay { today, yesterday }

/// "Log a workout" (#341, tracking #344): a short screen the + sheet opens.
///
/// **What to pick, in this order:** the plan's items; with no plan,
/// [activities] (onboarding's, passed in by the app: this package never
/// reads onboarding); the workout types Apple Health recorded in the last 90
/// days, when Health is connected; then "Something else", for a name of the
/// person's own or Apple's list. One tap on a choice, optionally the day
/// (today by default, yesterday allowed, nothing in the future) and minutes
/// (1 to 1,440, never a goal), then **Log workout** (`logWorkout`,
/// WorkoutLogged).
///
/// **No calories**, estimated or typed (`docs/technical_decisions.md`,
/// "Addendum: logging a workout by hand"), and nothing is written to Apple
/// Health. When Health already recorded one that looks the same that day
/// (`alreadyRecorded`), the screen says so before the save, since both count.
///
/// Callbacks only (CLAUDE.md §5): [onBack] and [onLogged], which receives the
/// stored workout so the app can show the undo banner. A failed save keeps
/// the screen as it was, with the failure.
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

  /// A workout was stored, and what it was picked from. The app closes the
  /// screen, shows the banner and sends the usage event.
  final void Function(LoggedWorkout workout, LogWorkoutSource source) onLogged;

  /// Onboarding's activities by name ("Tennis", "A run"), offered when
  /// there's no plan.
  final List<String> activities;

  @override
  ConsumerState<LogWorkoutModule> createState() => _LogWorkoutModuleState();
}

class _LogWorkoutModuleState extends ConsumerState<LogWorkoutModule> {
  final _name = TextEditingController();
  final _minutes = TextEditingController();
  _Choice? _picked;
  var _somethingElse = false;
  var _showList = false;
  String? _otherType;
  _LogDay _day = _LogDay.today;
  var _saving = false;
  Failure? _problem;

  @override
  void dispose() {
    _name.dispose();
    _minutes.dispose();
    super.dispose();
  }

  DateTime _midnightOf(_LogDay day) {
    final now = ref.read(workoutsClockProvider)().toLocal();
    final today = DateTime(now.year, now.month, now.day);
    return day == _LogDay.today
        ? today
        : DateTime(today.year, today.month, today.day - 1);
  }

  /// The minutes typed: `null` when blank, `-1` when not 1 to 1,440.
  int? get _minutesValue {
    final text = _minutes.text.trim();
    if (text.isEmpty) return null;
    final n = int.tryParse(text);
    return n == null || n < 1 || n > loggedWorkoutMaxMinutes ? -1 : n;
  }

  /// Apple's type picked from the list, while the name still says it: typing
  /// something else over it makes it the person's own words again.
  String? get _typeOfName {
    final code = _otherType;
    return code != null && _name.text.trim() == workoutTypeName(code)
        ? code
        : null;
  }

  _Choice? get _choice => _somethingElse
      ? (_name.text.trim().isEmpty
            ? null
            : _Choice(
                _name.text.trim(),
                LogWorkoutSource.other,
                activityType: _typeOfName,
              ))
      : _picked;

  /// Domain event: a choice picked (local UI state only).
  void _pick(_Choice choice) => setState(() {
    _somethingElse = false;
    _showList = false;
    _picked = choice;
    _problem = null;
  });

  /// Domain event: "Something else" opened (local UI state only).
  void _openSomethingElse() => setState(() {
    _somethingElse = true;
    _picked = null;
    _problem = null;
  });

  Future<void> _log() async {
    final choice = _choice;
    if (choice == null || _minutesValue == -1) return;
    setState(() {
      _saving = true;
      _problem = null;
    });
    final result = await ref
        .read(workoutsControllerProvider.notifier)
        .logWorkout(
          date: _midnightOf(_day),
          name: choice.name,
          planItemId: choice.planItemId,
          activityType: choice.activityType,
          minutes: _minutesValue,
        );
    if (!mounted) return;
    switch (result) {
      case Ok(:final value):
        setState(() => _saving = false);
        widget.onLogged(value, choice.source);
      case Err(:final failure):
        setState(() {
          _saving = false;
          _problem = failure;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(workoutsControllerProvider);
    final stored = data.value;
    final recorded = ref.watch(recordedWorkoutTypesProvider).value ?? const [];
    final day = _midnightOf(_day);
    final recordedThatDay = ref
        .watch(recordedWorkoutsProvider(day, day))
        .value
        ?.workouts;
    final choices = _choices(stored, recorded);
    final choice = _choice;
    final minutesBad = _minutesValue == -1;
    final already = choice != null && stored != null && recordedThatDay != null
        ? alreadyRecorded(
            workouts: recordedThatDay,
            links: stored.links,
            day: day,
            planItemId: choice.planItemId,
            activityType: choice.activityType,
          )
        : null;
    return WorkoutScreen(
      title: WorkoutCopy.logTitle,
      onBack: _saving ? null : widget.onBack,
      screenKey: const Key('logWorkoutScreen'),
      children: [
        const WorkoutHeading(WorkoutCopy.logWhat),
        const SizedBox(height: 10),
        SteadyLoading(
          loading: data.isLoading,
          label: WorkoutCopy.loading,
          skeleton: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              SteadySkeleton.line(widthFactor: 0.6),
              SteadySkeleton.line(widthFactor: 0.4),
            ],
          ),
          child: data.hasError && stored == null
              ? Text(
                  WorkoutCopy.readFailed(_message(data.error)),
                  key: const Key('logWorkoutReadError'),
                  style: context.steadyType.body,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final c in choices)
                          WorkoutChip(
                            key: Key('logChoice_${c.name}'),
                            label: c.name,
                            selected: !_somethingElse && _picked == c,
                            onPressed: _saving ? null : () => _pick(c),
                          ),
                        WorkoutChip(
                          key: const Key('logChoiceOther'),
                          label: WorkoutCopy.logSomethingElse,
                          selected: _somethingElse,
                          onPressed: _saving ? null : _openSomethingElse,
                        ),
                      ],
                    ),
                    if (_somethingElse) ...[
                      const SizedBox(height: 12),
                      Semantics(
                        label: WorkoutCopy.nameLabel,
                        textField: true,
                        child: TextField(
                          key: const Key('logWorkoutName'),
                          controller: _name,
                          enabled: !_saving,
                          placeholder: const Text(
                            WorkoutCopy.logOtherPlaceholder,
                          ),
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(
                              workoutNameMaxChars,
                            ),
                          ],
                          textCapitalization: TextCapitalization.sentences,
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: GhostButton(
                          key: const Key('logChooseFromList'),
                          onPressed: _saving
                              ? null
                              : () => setState(() => _showList = !_showList),
                          child: const Text(WorkoutCopy.logChooseFromList),
                        ),
                      ),
                      if (_showList)
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final code in appleWorkoutTypes)
                              WorkoutChip(
                                key: Key('logType_$code'),
                                label: workoutTypeName(code),
                                selected: _otherType == code,
                                onPressed: _saving
                                    ? null
                                    : () => setState(() {
                                        _otherType = code;
                                        _name.text = workoutTypeName(code);
                                        _showList = false;
                                      }),
                              ),
                          ],
                        ),
                    ],
                    const SizedBox(height: 22),
                    const WorkoutHeading(WorkoutCopy.logWhen),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: [
                        WorkoutChip(
                          key: const Key('logDayToday'),
                          label: WorkoutCopy.logToday,
                          selected: _day == _LogDay.today,
                          onPressed: _saving
                              ? null
                              : () => setState(() => _day = _LogDay.today),
                        ),
                        WorkoutChip(
                          key: const Key('logDayYesterday'),
                          label: WorkoutCopy.logYesterday,
                          selected: _day == _LogDay.yesterday,
                          onPressed: _saving
                              ? null
                              : () => setState(() => _day = _LogDay.yesterday),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    const WorkoutHeading(WorkoutCopy.logMinutesLabel),
                    const SizedBox(height: 10),
                    Semantics(
                      label: WorkoutCopy.logMinutesLabel,
                      textField: true,
                      child: TextField(
                        key: const Key('logWorkoutMinutes'),
                        controller: _minutes,
                        enabled: !_saving,
                        placeholder: const Text(
                          WorkoutCopy.logMinutesPlaceholder,
                        ),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(4),
                        ],
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    if (minutesBad) ...[
                      const SizedBox(height: 8),
                      Text(
                        WorkoutCopy.logMinutesInvalid,
                        key: const Key('logMinutesInvalid'),
                        style: context.steadyType.body,
                      ),
                    ],
                    if (already != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        WorkoutCopy.logAlreadyRecorded(
                          workoutTypeName(already.activityType),
                        ),
                        key: const Key('logAlreadyRecorded'),
                        style: context.steadyType.body,
                      ),
                    ],
                    if (_problem case final problem?) ...[
                      const SizedBox(height: 14),
                      Text(
                        WorkoutCopy.saveFailed(problem.message),
                        key: const Key('logWorkoutProblem'),
                        style: context.steadyType.body,
                      ),
                    ],
                    const SizedBox(height: 22),
                    SizedBox(
                      height: 48,
                      child: PrimaryButton(
                        key: const Key('logWorkoutButton'),
                        onPressed: _saving || choice == null || minutesBad
                            ? null
                            : () => unawaited(_log()),
                        child: const Center(child: Text(WorkoutCopy.logButton)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      WorkoutCopy.logStorage,
                      key: const Key('logWorkoutStorage'),
                      style: context.steadyType.body,
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  String _message(Object? error) =>
      error is Failure ? error.message : 'Something went wrong';

  /// The choices above "Something else", in the order the issue gives:
  /// the plan, else onboarding's activities, then what Health recorded.
  List<_Choice> _choices(
    WorkoutsData? stored,
    List<RecordedWorkoutType> recorded,
  ) {
    final choices = <_Choice>[];
    final seen = <String>{};
    void add(_Choice c) {
      if (seen.add(c.name.toLowerCase())) choices.add(c);
    }

    final plan = stored?.plan.items ?? const <PlanItem>[];
    for (final item in plan) {
      add(_Choice(item.name, LogWorkoutSource.plan, planItemId: item.id));
    }
    if (plan.isEmpty) {
      for (final name in widget.activities) {
        add(_Choice(name, LogWorkoutSource.activity));
      }
    }
    for (final t in recorded) {
      add(
        _Choice(
          workoutTypeName(t.activityType),
          LogWorkoutSource.recorded,
          activityType: t.activityType,
        ),
      );
    }
    return choices;
  }
}
