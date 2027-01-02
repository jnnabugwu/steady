import 'package:onboarding_domain/onboarding_domain.dart';
import 'package:onboarding_presentation/src/onboarding_copy.dart';
import 'package:onboarding_presentation/src/onboarding_widgets.dart';
import 'package:onboarding_presentation/src/workout_setup.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:workouts_domain/workouts_domain.dart';

/// Screen 5 where this device has the workout week (#293): the activity
/// chips become the plan. Rows come from the workout types Apple Health has
/// recorded (each with a suggested times a week; "—" is not in the plan),
/// and the chips add a row of their own, so it works without Health too.
/// **Never asks which days**, and weekends stay as they are.
///
/// Loads [setup] first (a skeleton while it reads). Continue hands back the
/// plan, the links and the weekends; Skip hands nothing.
class WorkoutWeekScreen extends StatelessWidget {
  /// Creates screen 5's plan version.
  const WorkoutWeekScreen({
    required this.setup,
    required this.initial,
    required this.busy,
    required this.saveFailed,
    required this.onAnswer,
    required this.onSkip,
    super.key,
  });

  /// Health's recorded types and the stored plan.
  final Future<WorkoutSetup> setup;

  /// The answers already given (weekends, and activities when no plan is
  /// stored yet).
  final AboutMe initial;

  /// Whether the flow is saving.
  final bool busy;

  /// Whether the last save failed.
  final bool saveFailed;

  /// Continue, with the plan, the links and the weekends.
  final void Function(
    WorkoutPlan plan,
    Map<String, String?> links,
    WeekendShape? weekends,
  )
  onAnswer;

  /// Skip.
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) => FutureBuilder<WorkoutSetup>(
    future: setup,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return OnboardingPage(
          title: OnboardingCopy.weekTitle,
          reason: OnboardingCopy.weekFrequencyReason,
          saveFailed: saveFailed,
          primaryLabel: OnboardingCopy.continueLabel,
          onPrimary: null,
          onSkip: onSkip,
          body: const Column(
            key: Key('onboardingWeekLoading'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              SteadySkeleton.box(height: 72),
              SteadySkeleton.box(height: 72),
            ],
          ),
        );
      }
      return _Plan(
        setup: snapshot.data ?? WorkoutSetup.empty,
        initial: initial,
        busy: busy,
        saveFailed: saveFailed,
        onAnswer: onAnswer,
        onSkip: onSkip,
      );
    },
  );
}

class _Row {
  _Row({
    required this.key,
    required this.name,
    required this.times,
    this.typeCode,
    this.count,
    this.activity,
    this.itemId,
  });

  final String key;
  final String name;
  int? times;
  final String? typeCode;
  final int? count;
  final OnboardingActivity? activity;
  final String? itemId;
}

class _Plan extends StatefulWidget {
  const _Plan({
    required this.setup,
    required this.initial,
    required this.busy,
    required this.saveFailed,
    required this.onAnswer,
    required this.onSkip,
  });

  final WorkoutSetup setup;
  final AboutMe initial;
  final bool busy;
  final bool saveFailed;
  final void Function(WorkoutPlan, Map<String, String?>, WeekendShape?)
  onAnswer;
  final VoidCallback onSkip;

  @override
  State<_Plan> createState() => _PlanState();
}

class _PlanState extends State<_Plan> {
  static const _defaultTimes = 2;

  late final List<_Row> _health = _healthRows();
  late final List<_Row> _own = _ownRows();
  late WeekendShape? _weekends = widget.initial.weekends;

  @override
  void initState() {
    super.initState();
    _capDefaults();
  }

  /// Health's defaults and the stored plan can add up to more than the plan
  /// holds. Keep the stored items first, then the defaults in order, and
  /// leave the rest "—" so Continue never sends more than
  /// [workoutPlanMaxItems].
  void _capDefaults() {
    var kept = 0;
    final rows = [..._all.where((r) => r.itemId != null), ..._all];
    final seen = <_Row>{};
    for (final row in rows) {
      if (!seen.add(row) || row.times == null) continue;
      if (kept >= workoutPlanMaxItems) {
        row.times = null;
      } else {
        kept++;
      }
    }
  }

  List<_Row> _healthRows() {
    final setup = widget.setup;
    return [
      for (final s
          in setup.suggestions
              .where((s) => s.typeCode != otherWorkoutTypeCode)
              .take(workoutPlanMaxItems))
        _Row(
          key: s.typeCode,
          name: s.name,
          typeCode: s.typeCode,
          count: s.count,
          itemId: setup.links[s.typeCode],
          times: setup.isLinkedTo(s.typeCode)
              ? setup.timesFor(s.typeCode)
              : s.timesPerWeek,
        ),
    ];
  }

  /// Plan items no Health type is linked to (added with a chip, or by the
  /// editor later), and, with no plan stored, the activities answered
  /// before.
  List<_Row> _ownRows() {
    final setup = widget.setup;
    // Only an item a visible Health row stands for is hidden here: a type
    // Health didn't suggest this time (a failed or empty read, or older
    // than the window) keeps its linked item as a row of its own.
    final linkedIds = {for (final r in _health) ?r.itemId};
    final rows = <_Row>[];
    for (final item in setup.plan.items) {
      if (linkedIds.contains(item.id)) continue;
      final activity = _activityNamed(item.name);
      rows.add(
        _Row(
          key: activity == null ? 'item_${item.id}' : 'chip_${activity.name}',
          name: item.name,
          times: item.timesPerWeek,
          activity: activity,
          itemId: item.id,
        ),
      );
    }
    if (setup.plan.isEmpty) {
      for (final a in widget.initial.activities) {
        if (a == OnboardingActivity.other) continue;
        // A Health row for the same activity already stands for it.
        if (_health.any((r) => activityForTypeCode(r.typeCode!) == a)) {
          continue;
        }
        rows.add(
          _Row(
            key: 'chip_${a.name}',
            name: OnboardingCopy.activity(a),
            times: _defaultTimes,
            activity: a,
          ),
        );
      }
    }
    return rows;
  }

  static OnboardingActivity? _activityNamed(String name) {
    final lower = name.trim().toLowerCase();
    for (final a in OnboardingActivity.values) {
      if (a != OnboardingActivity.other &&
          OnboardingCopy.activity(a).toLowerCase() == lower) {
        return a;
      }
    }
    return null;
  }

  Iterable<_Row> get _all => [..._health, ..._own];

  int get _planned => {
    for (final r in _all)
      if (r.times != null) r.itemId ?? 'row_${r.key}',
  }.length;

  bool get _full => _planned >= workoutPlanMaxItems;

  bool get _answered => _planned > 0 || _weekends != null;

  /// Chips: the activities a Health row doesn't already stand for.
  List<OnboardingActivity> get _chips => [
    for (final a in OnboardingActivity.values)
      if (a != OnboardingActivity.other &&
          !_health.any((r) => activityForTypeCode(r.typeCode!) == a))
        a,
  ];

  _Row? _ownFor(OnboardingActivity a) {
    for (final r in _own) {
      if (r.activity == a) return r;
    }
    return null;
  }

  void _toggleChip(OnboardingActivity a) => setState(() {
    final existing = _ownFor(a);
    if (existing != null) {
      _own.remove(existing);
    } else if (!_full) {
      _own.add(
        _Row(
          key: 'chip_${a.name}',
          name: OnboardingCopy.activity(a),
          times: _defaultTimes,
          activity: a,
        ),
      );
    }
  });

  void _step(_Row row, int delta) => setState(() {
    final now = row.times;
    if (now == null) {
      if (delta > 0 && !_full) row.times = 1;
    } else {
      final next = now + delta;
      row.times = next < 1 ? null : (next > 7 ? 7 : next);
    }
  });

  void _continue() {
    final items = <PlanItem>[];
    final links = <String, String?>{
      // Types Health didn't suggest this time keep their stored link.
      ...widget.setup.links,
    };
    final ids = <String>{};
    // A row new to the plan gets an id the one way every screen makes them
    // (`newPlanItemId`); a stored item keeps its own, so its links and
    // answers survive.
    final now = DateTime.now();
    var sequence = 0;
    for (final row in _all) {
      final id = row.itemId ?? newPlanItemId(now, sequence++);
      // Two Health types can share one plan item: it's sent once.
      if (row.times != null && ids.add(id)) {
        // A stored item keeps what this screen doesn't show: its days and
        // the workouts inside it.
        final stored = widget.setup.plan.itemById(id);
        items.add(
          stored?.copyWith(name: row.name, timesPerWeek: row.times!) ??
              PlanItem(id: id, name: row.name, timesPerWeek: row.times!),
        );
      }
      if (row.typeCode != null) {
        links[row.typeCode!] = row.times == null ? null : id;
      }
    }
    // A link to an item that's no longer in the plan is cleared.
    for (final key in links.keys.toList()) {
      if (links[key] != null && !ids.contains(links[key])) links[key] = null;
    }
    widget.onAnswer(WorkoutPlan(items: items), links, _weekends);
  }

  @override
  Widget build(BuildContext context) {
    final chips = _chips;
    final hasHealth = _health.isNotEmpty;
    return SteadyFlatSections(
      child: OnboardingPage(
        title: OnboardingCopy.weekTitle,
        reason: OnboardingCopy.weekFrequencyReason,
        saveFailed: widget.saveFailed,
        primaryLabel: OnboardingCopy.continueLabel,
        onPrimary: _answered && !widget.busy ? _continue : null,
        onSkip: widget.busy ? null : widget.onSkip,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OnboardingGroupHeading(
              hasHealth
                  ? OnboardingCopy.fromHealthHeading
                  : OnboardingCopy.activitiesHeading,
            ),
            const SizedBox(height: 10),
            if (hasHealth)
              for (final row in _health) ...[
                _PlanRow(
                  row: row,
                  onFewer: () => _step(row, -1),
                  onMore: () => _step(row, 1),
                  canAdd: !_full || row.times != null,
                ),
                const SizedBox(height: 8),
              ],
            for (final row in _own) ...[
              _PlanRow(
                row: row,
                onFewer: () => _step(row, -1),
                onMore: () => _step(row, 1),
                canAdd: !_full || row.times != null,
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 6),
            if (hasHealth) ...[
              const OnboardingGroupHeading(OnboardingCopy.somethingElseHeading),
              const SizedBox(height: 10),
            ],
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in chips)
                  OnboardingChip(
                    key: Key('onboardingOption_${a.name}'),
                    label: OnboardingCopy.activity(a),
                    selected: _ownFor(a) != null,
                    onPressed: _ownFor(a) == null && _full
                        ? null
                        : () => _toggleChip(a),
                  ),
              ],
            ),
            if (_full) ...[
              const SizedBox(height: 10),
              Text(
                OnboardingCopy.planFull,
                key: const Key('onboardingPlanFull'),
                style: context.steadyType.body.copyWith(
                  color: context.steadyColors.textTertiary,
                ),
              ),
            ],
            const SizedBox(height: 28),
            const OnboardingGroupHeading(OnboardingCopy.weekendsHeading),
            const SizedBox(height: 10),
            OnboardingChoiceList<WeekendShape>(
              options: WeekendShape.values,
              label: OnboardingCopy.weekends,
              isSelected: (weekends) => weekends == _weekends,
              // Tapping the chosen one again clears it.
              onPressed: (weekends) => setState(
                () => _weekends = _weekends == weekends ? null : weekends,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One plan row: its name, what Health recorded (for a recorded type), and a
/// stepper with the times a week, "—" when it isn't in the plan.
class _PlanRow extends StatelessWidget {
  const _PlanRow({
    required this.row,
    required this.onFewer,
    required this.onMore,
    required this.canAdd,
  });

  final _Row row;
  final VoidCallback onFewer;
  final VoidCallback onMore;
  final bool canAdd;

  @override
  Widget build(BuildContext context) {
    final times = row.times;
    final detail = row.count == null
        ? null
        : OnboardingCopy.recordedWorkouts(
            row.count!,
            suggestedTimesPerWeek(row.count!),
          );
    return GlassCard(
      key: Key('onboardingPlanRow_${row.key}'),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.name,
                  style: context.steadyType.body.copyWith(
                    color: context.steadyColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (detail != null)
                  Text(
                    detail,
                    style: context.steadyType.body.copyWith(
                      color: context.steadyColors.textTertiary,
                    ),
                  ),
              ],
            ),
          ),
          Semantics(
            label: OnboardingCopy.fewerTimes(row.name),
            button: true,
            child: IconButton.outline(
              key: Key('onboardingPlanFewer_${row.key}'),
              icon: const Icon(LucideIcons.minus),
              onPressed: times == null ? null : onFewer,
            ),
          ),
          Semantics(
            label: OnboardingCopy.timesPerWeekLabel(row.name, times),
            excludeSemantics: true,
            child: SizedBox(
              width: 44,
              child: Text(
                OnboardingCopy.timesPerWeek(times),
                key: Key('onboardingPlanTimes_${row.key}'),
                textAlign: TextAlign.center,
                style: context.steadyType.body.copyWith(
                  color: context.steadyColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          Semantics(
            label: OnboardingCopy.moreTimes(row.name),
            button: true,
            child: IconButton.outline(
              key: Key('onboardingPlanMore_${row.key}'),
              icon: const Icon(LucideIcons.plus),
              onPressed: (times ?? 0) >= 7 || !canAdd ? null : onMore,
            ),
          ),
        ],
      ),
    );
  }
}
