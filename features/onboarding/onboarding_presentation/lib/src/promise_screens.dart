import 'dart:async';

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

/// Screen 10 where there are weekly promises: the cairn, and the evening
/// reminder, on until the person says otherwise. iOS's own question comes
/// only when they finish with it on; a "no" turns the switch off and says
/// so once, and the next press finishes.
class CairnReminderScreen extends StatefulWidget {
  /// Creates screen 10.
  const CairnReminderScreen({
    required this.stones,
    required this.reminder,
    required this.busy,
    required this.saveFailed,
    required this.onFinish,
    this.workoutReminders,
    super.key,
  });

  /// The cairn: every step's stone, then tonight's, pending.
  final List<OnboardingStone> stones;

  /// The evening reminder.
  final OnboardingReminder reminder;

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

  @override
  void initState() {
    super.initState();
    unawaited(_readTime());
  }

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
    final waiting = _asking || widget.busy;
    return OnboardingPage(
      title: OnboardingCopy.cairnTitle,
      reason: OnboardingCopy.cairnNext,
      saveFailed: widget.saveFailed,
      primaryLabel: OnboardingCopy.goToToday,
      onPrimary: waiting ? null : () => unawaited(_finish()),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CairnWithTortoise(stones: widget.stones),
          const SizedBox(height: 28),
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
                            OnboardingCopy.eveningReminderDetail,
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
