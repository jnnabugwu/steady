import 'package:food_log_presentation/src/food_format.dart';
import 'package:food_log_presentation/src/food_log_copy.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// [time] on [yesterday] or today (relative to [now]), or `null` when that
/// would be later than [now]: a meal can be from earlier today or
/// yesterday, never the future (`validateFoodTime`).
DateTime? mealTimeFor({
  required bool yesterday,
  required TimeOfDay time,
  required DateTime now,
}) {
  final today = foodDay(now);
  final at = DateTime(
    today.year,
    today.month,
    today.day - (yesterday ? 1 : 0),
    time.hour,
    time.minute,
  );
  return at.isAfter(now.toLocal()) ? null : at;
}

/// A meal's day and time ("Today, 8:10 AM"), with ✎ to change it: today or
/// yesterday, and the time. A time later than [now] isn't taken; the row
/// says so (`FoodLogCopy.timeInFuture`).
class MealTimeRow extends StatefulWidget {
  /// Creates the row for [at].
  const MealTimeRow({
    required this.at,
    required this.now,
    required this.onChanged,
    this.enabled = true,
    super.key,
  });

  /// The meal's time.
  final DateTime at;

  /// Now: what today and yesterday are, and the latest time allowed.
  final DateTime now;

  /// Called with a new time, never later than [now].
  final ValueChanged<DateTime> onChanged;

  /// Whether ✎ works.
  final bool enabled;

  @override
  State<MealTimeRow> createState() => _MealTimeRowState();
}

class _MealTimeRowState extends State<MealTimeRow> {
  var _open = false;
  var _tooLate = false;

  bool get _yesterday => foodDay(widget.at).isBefore(foodDay(widget.now));

  void _pick({bool? yesterday, TimeOfDay? time}) {
    final local = widget.at.toLocal();
    final at = mealTimeFor(
      yesterday: yesterday ?? _yesterday,
      time: time ?? TimeOfDay(hour: local.hour, minute: local.minute),
      now: widget.now,
    );
    setState(() => _tooLate = at == null);
    if (at != null) widget.onChanged(at);
  }

  @override
  Widget build(BuildContext context) {
    final local = widget.at.toLocal();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                foodDayTimeLabel(widget.at, now: widget.now),
                key: const Key('mealTime'),
                style: context.steadyType.body.copyWith(
                  color: context.steadyColors.textPrimary,
                ),
              ),
            ),
            Semantics(
              label: FoodLogCopy.changeTime,
              button: true,
              excludeSemantics: true,
              child: IconButton.ghost(
                key: const Key('mealTimeEdit'),
                icon: Icon(_open ? LucideIcons.check : LucideIcons.pencil),
                onPressed: widget.enabled
                    ? () => setState(() {
                        _open = !_open;
                        _tooLate = false;
                      })
                    : null,
              ),
            ),
          ],
        ),
        if (_open) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Toggle(
                key: const Key('mealTimeToday'),
                value: !_yesterday,
                onChanged: (_) => _pick(yesterday: false),
                child: const Text(FoodLogCopy.today),
              ),
              Toggle(
                key: const Key('mealTimeYesterday'),
                value: _yesterday,
                onChanged: (_) => _pick(yesterday: true),
                child: const Text(FoodLogCopy.yesterday),
              ),
              TimePicker(
                key: const Key('mealTimePicker'),
                value: TimeOfDay(hour: local.hour, minute: local.minute),
                onChanged: (time) {
                  if (time != null) _pick(time: time);
                },
              ),
            ],
          ),
          if (_tooLate)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                FoodLogCopy.timeInFuture,
                key: const Key('mealTimeTooLate'),
                style: context.steadyType.body,
              ),
            ),
        ],
      ],
    );
  }
}
