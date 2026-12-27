import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:workouts_domain/workouts_domain.dart';
import 'package:workouts_presentation/src/workout_copy.dart';
import 'package:workouts_presentation/src/workout_types.dart';
import 'package:workouts_presentation/src/workout_widgets.dart';

/// The longest name a plan item takes, in characters.
const int workoutNameMaxChars = 40;

/// The plan's items, each with a name, a times-a-week stepper and (when
/// [showDays]) optional days, plus "+ Add a workout". A controlled widget:
/// it holds no plan, it shows [items] and reports every change through
/// [onChanged] (the plan screen and the setup both keep the draft).
///
/// Up to [workoutPlanMaxItems]; at the limit the add row says so. Items get
/// their ids from [newId].
class WorkoutPlanEditor extends StatelessWidget {
  /// Creates the editor.
  const WorkoutPlanEditor({
    required this.items,
    required this.onChanged,
    required this.newId,
    this.showDays = true,
    this.enabled = true,
    this.detailFor,
    super.key,
  });

  /// The draft's items, in order.
  final List<PlanItem> items;

  /// The draft after a change.
  final ValueChanged<List<PlanItem>> onChanged;

  /// A fresh id for an item added here.
  final String Function() newId;

  /// Whether each item offers days.
  final bool showDays;

  /// Whether it can be edited (off while a save runs).
  final bool enabled;

  /// A line under an item's name ("Linked: Tennis"), or `null`.
  final String? Function(PlanItem item)? detailFor;

  void _replace(PlanItem next) => onChanged([
    for (final i in items)
      if (i.id == next.id) next else i,
  ]);

  @override
  Widget build(BuildContext context) {
    final full = items.length >= workoutPlanMaxItems;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        for (final item in items)
          _ItemCard(
            key: ValueKey('workoutItem-${item.id}'),
            item: item,
            showDays: showDays,
            enabled: enabled,
            detail: detailFor?.call(item),
            onChanged: _replace,
            onRemoved: () => onChanged([
              for (final i in items)
                if (i.id != item.id) i,
            ]),
          ),
        if (full)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              WorkoutCopy.planFull,
              key: const Key('workoutPlanFull'),
              style: context.steadyType.body,
            ),
          )
        else
          Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              height: 48,
              child: GhostButton(
                key: const Key('workoutAdd'),
                leading: const Icon(LucideIcons.plus),
                onPressed: enabled
                    ? () => onChanged([
                        ...items,
                        PlanItem(id: newId(), name: '', timesPerWeek: 1),
                      ])
                    : null,
                child: const Text(WorkoutCopy.addWorkout),
              ),
            ),
          ),
      ],
    );
  }
}

class _ItemCard extends StatefulWidget {
  const _ItemCard({
    required this.item,
    required this.showDays,
    required this.enabled,
    required this.detail,
    required this.onChanged,
    required this.onRemoved,
    super.key,
  });

  final PlanItem item;
  final bool showDays;
  final bool enabled;
  final String? detail;
  final ValueChanged<PlanItem> onChanged;
  final VoidCallback onRemoved;

  @override
  State<_ItemCard> createState() => _ItemCardState();
}

class _ItemCardState extends State<_ItemCard> {
  late final TextEditingController _name = TextEditingController(
    text: widget.item.name,
  );

  @override
  void didUpdateWidget(_ItemCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The parent can change the name (a trimmed save): follow it, but never
    // rewrite what's being typed.
    if (widget.item.name != oldWidget.item.name &&
        widget.item.name != _name.text) {
      _name.text = widget.item.name;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _times(int delta) {
    final next = (widget.item.timesPerWeek + delta).clamp(1, 7);
    if (next != widget.item.timesPerWeek) {
      widget.onChanged(widget.item.copyWith(timesPerWeek: next));
    }
  }

  void _toggleDay(int weekday) {
    final days = {...widget.item.days};
    if (!days.remove(weekday)) days.add(weekday);
    widget.onChanged(widget.item.copyWith(days: days.toList()..sort()));
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final label = item.name.trim().isEmpty ? 'workout' : item.name.trim();
    final detail = widget.detail;
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: Semantics(
                  label: WorkoutCopy.nameLabel,
                  textField: true,
                  child: TextField(
                    key: Key('workoutName-${item.id}'),
                    controller: _name,
                    enabled: widget.enabled,
                    placeholder: const Text(WorkoutCopy.namePlaceholder),
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(workoutNameMaxChars),
                    ],
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (text) =>
                        widget.onChanged(item.copyWith(name: text)),
                  ),
                ),
              ),
              Semantics(
                label: '${WorkoutCopy.removeItem} $label',
                button: true,
                excludeSemantics: true,
                child: IconButton.ghost(
                  key: Key('workoutRemove-${item.id}'),
                  icon: const Icon(LucideIcons.trash2),
                  onPressed: widget.enabled ? widget.onRemoved : null,
                ),
              ),
            ],
          ),
          if (detail != null) Text(detail, style: context.steadyType.body),
          Semantics(
            container: true,
            label: WorkoutCopy.timesSemantics(label, item.timesPerWeek),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              spacing: 12,
              children: [
                Semantics(
                  label: WorkoutCopy.fewer,
                  button: true,
                  excludeSemantics: true,
                  onTap: widget.enabled && item.timesPerWeek > 1
                      ? () => _times(-1)
                      : null,
                  child: IconButton.outline(
                    key: Key('workoutFewer-${item.id}'),
                    icon: const Icon(LucideIcons.minus),
                    onPressed: widget.enabled && item.timesPerWeek > 1
                        ? () => _times(-1)
                        : null,
                  ),
                ),
                ExcludeSemantics(
                  child: SizedBox(
                    width: 36,
                    child: Text(
                      WorkoutCopy.times(item.timesPerWeek),
                      key: Key('workoutTimes-${item.id}'),
                      textAlign: TextAlign.center,
                      style: context.steadyType.metricValue,
                    ),
                  ),
                ),
                Semantics(
                  label: WorkoutCopy.more,
                  button: true,
                  excludeSemantics: true,
                  onTap: widget.enabled && item.timesPerWeek < 7
                      ? () => _times(1)
                      : null,
                  child: IconButton.outline(
                    key: Key('workoutMore-${item.id}'),
                    icon: const Icon(LucideIcons.plus),
                    onPressed: widget.enabled && item.timesPerWeek < 7
                        ? () => _times(1)
                        : null,
                  ),
                ),
              ],
            ),
          ),
          if (widget.showDays) ...[
            Text(WorkoutCopy.daysLabel, style: context.steadyType.body),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (weekday, letter) in workoutDayLetters)
                  WorkoutChip(
                    key: Key('workoutDay-${item.id}-$weekday'),
                    label: letter,
                    semanticsLabel: _dayNames[weekday - 1],
                    round: true,
                    selected: item.days.contains(weekday),
                    onPressed: widget.enabled
                        ? () => _toggleDay(weekday)
                        : null,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

const _dayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
