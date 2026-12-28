import 'dart:async';

import 'package:checkin_domain/checkin_domain.dart' show CheckInStatus;
import 'package:flutter/services.dart';
import 'package:onboarding_presentation/src/onboarding_copy.dart';
import 'package:onboarding_presentation/src/onboarding_promise.dart';
import 'package:onboarding_presentation/src/onboarding_screens.dart';
import 'package:onboarding_presentation/src/onboarding_widgets.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Screen 9 where there are weekly promises (#403): one promise for this
/// week, picked from a few or written, or skipped (Today then offers it).
class PromiseScreen extends StatefulWidget {
  /// Creates screen 9.
  const PromiseScreen({
    required this.promise,
    required this.busy,
    required this.saveFailed,
    required this.onAnswer,
    required this.onSkip,
    super.key,
  });

  /// The suggestions, the length limit and this week's promise.
  final OnboardingPromise promise;

  /// Whether the promise is being saved.
  final bool busy;

  /// Whether the last save failed.
  final bool saveFailed;

  /// Continue, with the promise's words, trimmed and never empty.
  final void Function(String text) onAnswer;

  /// Skip.
  final VoidCallback onSkip;

  @override
  State<PromiseScreen> createState() => _PromiseScreenState();
}

class _PromiseScreenState extends State<PromiseScreen> {
  final TextEditingController _text = TextEditingController();

  @override
  void initState() {
    super.initState();
    unawaited(_fillIn());
  }

  /// Coming back to this screen shows the promise already made.
  Future<void> _fillIn() async {
    final made = await widget.promise.load();
    if (!mounted || made == null || _text.text.isNotEmpty) return;
    setState(() => _text.text = made);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = _text.text.trim();
    return OnboardingPage(
      title: OnboardingCopy.promiseTitle,
      reason: OnboardingCopy.promiseReason,
      saveFailed: widget.saveFailed,
      primaryLabel: OnboardingCopy.promiseContinue,
      onPrimary: words.isEmpty || widget.busy
          ? null
          : () => widget.onAnswer(words),
      onSkip: widget.busy ? null : widget.onSkip,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          for (final (i, suggestion) in widget.promise.suggestions.indexed)
            OnboardingChoiceRow(
              key: Key('onboardingPromise_$i'),
              label: suggestion,
              selected: words == suggestion,
              onPressed: () => setState(() => _text.text = suggestion),
            ),
          const SizedBox(height: 8),
          const OnboardingGroupHeading(OnboardingCopy.promiseOwn),
          TextField(
            key: const Key('onboardingPromiseField'),
            controller: _text,
            enabled: !widget.busy,
            placeholder: const Text(OnboardingCopy.promisePlaceholder),
            maxLength: widget.promise.maxLength,
            maxLengthEnforcement: MaxLengthEnforcement.enforced,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
    );
  }
}

/// Screen 10 where there are weekly promises: the cairn, today's check-in
/// (optional, #512), whose stone lands on it, and the evening reminder, on
/// until the person says otherwise. iOS's own question comes only when they
/// finish with it on; a "no" turns the switch off and says so once, and the
/// next press finishes.
class CairnReminderScreen extends StatefulWidget {
  /// Creates screen 10.
  const CairnReminderScreen({
    required this.stones,
    required this.reminder,
    required this.busy,
    required this.saveFailed,
    required this.onFinish,
    this.checkIn,
    this.readPromise,
    this.workoutReminders,
    super.key,
  });

  /// The cairn: every step's stone, then tonight's, pending.
  final List<OnboardingStone> stones;

  /// The evening reminder.
  final OnboardingReminder reminder;

  /// Today's check-in, or `null` for none here.
  final OnboardingCheckIn? checkIn;

  /// This week's promise, which the check-in is about when there is one.
  final Future<String?> Function()? readPromise;

  /// Whether finishing is being saved.
  final bool busy;

  /// Whether the last save failed.
  final bool saveFailed;

  /// "Go to Today", once the reminder is settled.
  final VoidCallback onFinish;

  /// The workout reminders' switches, with a workout plan.
  final Widget? workoutReminders;

  @override
  State<CairnReminderScreen> createState() => _CairnReminderScreenState();
}

class _CairnReminderScreenState extends State<CairnReminderScreen> {
  bool _on = true;
  bool _asking = false;
  bool _refused = false;

  /// `null` until the stored time is read.
  ReminderTime? _time;

  /// Today's answer, or `null` for none yet.
  CheckInStatus? _today;
  String? _promise;

  /// Whether what's stored for today is known: no answers to tap before.
  bool _checkInRead = false;
  bool _saving = false;
  bool _checkInFailed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_readTime());
    unawaited(_readCheckIn());
  }

  Future<void> _readCheckIn() async {
    final checkIn = widget.checkIn;
    if (checkIn == null) return;
    final promise = await widget.readPromise?.call();
    final today = await checkIn.load();
    if (!mounted) return;
    setState(() {
      _promise = promise;
      _today = today;
      _checkInRead = true;
    });
  }

  Future<void> _answer(OnboardingCheckIn checkIn, CheckInStatus status) async {
    if (_saving || status == _today) return;
    setState(() => _saving = true);
    var saved = false;
    try {
      saved = await checkIn.save(status);
    } on Object catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'onboarding_presentation',
          context: ErrorDescription("while saving today's check-in"),
        ),
      );
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _checkInFailed = !saved;
      if (saved) _today = status;
    });
  }

  /// The cairn, with today's stone in the pending place once there's an
  /// answer: a full stone whatever it was.
  List<OnboardingStone> get _stones => [
    for (final stone in widget.stones)
      if (stone == OnboardingStone.pending && _today != null)
        OnboardingStone.placed
      else
        stone,
  ];

  Future<void> _readTime() async {
    final time = await widget.reminder.readTime();
    if (mounted) setState(() => _time ??= time);
  }

  Future<void> _finish() async {
    if (_asking) return;
    setState(() => _asking = true);
    var settled = true;
    try {
      if (_on) {
        settled = await widget.reminder.turnOn(
          _time ?? await widget.reminder.readTime(),
        );
      } else if (!_refused) {
        // After iOS's "no" there's nothing to turn off, and it wasn't the
        // person's choice about the reminder.
        await widget.reminder.turnOff();
      }
    } on Object catch (error, stack) {
      // The reminder can be set later in Settings; onboarding still ends.
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'onboarding_presentation',
          context: ErrorDescription('while setting the evening reminder'),
        ),
      );
    }
    if (!mounted) return;
    setState(() {
      _asking = false;
      if (!settled) {
        _on = false;
        _refused = true;
      }
    });
    if (settled) widget.onFinish();
  }

  @override
  Widget build(BuildContext context) {
    final time = _time;
    final waiting = _asking || _saving || widget.busy;
    final checkIn = widget.checkIn;
    return OnboardingPage(
      title: OnboardingCopy.cairnTitle,
      reason: _today == null
          ? OnboardingCopy.cairnNext
          : OnboardingCopy.cairnToday,
      saveFailed: widget.saveFailed,
      primaryLabel: OnboardingCopy.goToToday,
      onPrimary: waiting ? null : () => unawaited(_finish()),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CairnWithTortoise(stones: _stones),
          const SizedBox(height: 28),
          if (checkIn != null) ...[
            _TodaysCheckIn(
              answer: _today,
              promise: _promise,
              label: checkIn.label,
              failed: _checkInFailed,
              onAnswer: waiting || !_checkInRead
                  ? null
                  : (status) => unawaited(_answer(checkIn, status)),
            ),
            const SizedBox(height: 28),
          ],
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            OnboardingCopy.eveningReminder,
                            style: context.steadyType.body.copyWith(
                              color: context.steadyColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            _today == null
                                ? OnboardingCopy.eveningReminderDetail
                                : OnboardingCopy.eveningReminderTomorrow,
                            key: const Key('onboardingEveningReminderLine'),
                            style: context.steadyType.body.copyWith(
                              color: context.steadyColors.textTertiary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Semantics(
                      label: OnboardingCopy.eveningReminder,
                      child: Switch(
                        key: const Key('onboardingEveningReminder'),
                        value: _on,
                        onChanged: waiting
                            ? null
                            : (on) => setState(() {
                                _on = on;
                                _refused = false;
                              }),
                      ),
                    ),
                  ],
                ),
                if (_on && time != null)
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          OnboardingCopy.eveningReminderTime,
                          style: context.steadyType.body,
                        ),
                      ),
                      TimePicker(
                        key: const Key('onboardingEveningReminderTime'),
                        value: TimeOfDay(hour: time.hour, minute: time.minute),
                        dialogTitle: const Text(
                          OnboardingCopy.eveningReminderTime,
                        ),
                        enabled: !waiting,
                        onChanged: (picked) {
                          if (picked == null) return;
                          setState(
                            () => _time = (
                              hour: picked.hour,
                              minute: picked.minute,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                if (_refused)
                  Text(
                    OnboardingCopy.remindersNotAllowed,
                    key: const Key('onboardingEveningReminderNotAllowed'),
                    style: context.steadyType.body.copyWith(
                      color: context.steadyColors.textTertiary,
                    ),
                  ),
              ],
            ),
          ),
          if (widget.workoutReminders case final workouts?) ...[
            const SizedBox(height: 14),
            workouts,
          ],
        ],
      ),
    );
  }
}

/// Today's check-in on screen 10: the question, the promise it's about, and
/// the three answers. The chosen one stays marked, so it can be changed.
class _TodaysCheckIn extends StatelessWidget {
  const _TodaysCheckIn({
    required this.answer,
    required this.promise,
    required this.label,
    required this.failed,
    required this.onAnswer,
  });

  final CheckInStatus? answer;
  final String? promise;
  final String Function(CheckInStatus status, {required bool promised}) label;
  final bool failed;

  /// `null` while it can't be answered: still reading, saving or finishing.
  final ValueChanged<CheckInStatus>? onAnswer;

  @override
  Widget build(BuildContext context) {
    final answered = onAnswer;
    return Column(
      key: const Key('onboardingCheckIn'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const OnboardingGroupHeading(OnboardingCopy.checkInTitle),
        const SizedBox(height: 4),
        if (promise case final promise?)
          Text(
            'Your promise: $promise',
            key: const Key('onboardingCheckInPromise'),
            style: context.steadyType.body,
          ),
        Text(
          failed
              ? OnboardingCopy.checkInSaveFailed
              : answer == null
              ? OnboardingCopy.checkInReason
              : OnboardingCopy.checkInSaved,
          key: const Key('onboardingCheckInLine'),
          style: context.steadyType.body.copyWith(
            color: context.steadyColors.textTertiary,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final status in CheckInStatus.values)
              OnboardingChip(
                key: Key('onboardingCheckIn_${status.name}'),
                label: label(status, promised: promise != null),
                selected: status == answer,
                onPressed: answered == null ? null : () => answered(status),
              ),
          ],
        ),
      ],
    );
  }
}
