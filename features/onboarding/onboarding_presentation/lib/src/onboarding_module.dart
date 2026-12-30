import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:onboarding_domain/onboarding_domain.dart';
import 'package:onboarding_presentation/src/first_week_suggestions.dart';
import 'package:onboarding_presentation/src/onboarding_controller.dart';
import 'package:onboarding_presentation/src/onboarding_copy.dart';
import 'package:onboarding_presentation/src/onboarding_flow_state.dart';
import 'package:onboarding_presentation/src/onboarding_promise.dart';
import 'package:onboarding_presentation/src/onboarding_screens.dart';
import 'package:onboarding_presentation/src/onboarding_source.dart';
import 'package:onboarding_presentation/src/onboarding_widgets.dart';
import 'package:onboarding_presentation/src/promise_screens.dart';
import 'package:onboarding_presentation/src/workout_setup.dart';
import 'package:onboarding_presentation/src/workout_week_screen.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:workouts_domain/workouts_domain.dart';

/// Onboarding: ten screens, one decision each, with the cairn as the
/// progress bar (docs/design/onboarding.md). Opens on the screen the person
/// was last on, with their answers filled in.
///
/// **Nothing traps anyone.** Every question has Skip (a dimmer stone, no
/// answer saved), and "Not now" in the corner of screens 1–9 leaves at
/// once, marking onboarding done (`leaveOnboarding`) and then calling
/// [onLeft]. A save that fails is a quiet line, never a dead end; a read
/// that fails offers to try again or leave.
///
/// Knows nothing about routing, analytics, Apple Health or the coach
/// (CLAUDE.md §5): the app wires each callback. Built from `shadcn_flutter`
/// and `ui_kit` only.
class OnboardingModule extends ConsumerWidget {
  /// Creates the flow.
  const OnboardingModule({
    required this.onFinished,
    required this.onLeft,
    required this.onSourceChosen,
    required this.onHealthRequested,
    required this.onConsentRequested,
    this.onStepShown,
    this.workouts,
    this.onWorkoutRemindersChosen,
    this.onWorkoutRemindersRead,
    this.promise,
    super.key,
  });

  /// Screen 10's "Go to Today", after onboarding is marked done (even if
  /// that save failed: the person goes on either way). The app goes to
  /// Today.
  final void Function() onFinished;

  /// "Not now" on screen `at`, after onboarding is marked done (even if
  /// that save failed). The app sends `onboarding_exited` with `at`'s code
  /// (`at.name`) and goes to Today. `at` is `null` when the screen isn't
  /// known: "Not now" after the stored answers couldn't be read.
  final void Function(OnboardingStep? at) onLeft;

  /// Screen 3 answered: `code` is an [OnboardingSource]'s code (`friend`,
  /// `instagram`, `reddit`, `appStore`, `tiktok`, `founder`, `other`).
  /// Called only when an answer is chosen and Continue tapped; never on Skip
  /// or "Not now". Nothing is stored. The app sends `onboarding_source`.
  final void Function(String code) onSourceChosen;

  /// Screen 4's "Connect Apple Health": the app asks for Apple Health and
  /// completes once the system sheet is answered. The flow moves on
  /// whatever the answer, and if this throws (the error is reported).
  final Future<void> Function() onHealthRequested;

  /// Screen 8's "Turn on the coach": the app shows the coach's consent
  /// screen and completes with whether consent was given. Either answer
  /// moves on; a throw counts as `false` (and is reported). Any note typed
  /// is saved with it.
  final Future<bool> Function() onConsentRequested;

  /// A screen came up: the one the flow opens on (the first, or where the
  /// person left off), then each one moved to, forward or back. The app
  /// sends `onboarding_step_viewed`. Optional: nothing happens without it.
  final void Function(OnboardingStep step)? onStepShown;

  /// Where this device has the workout week (#293): screen 5's activity
  /// chips become the plan, from what Apple Health recorded. The app reads
  /// Health and stores the plan; `null` keeps the plain chips. Never asks
  /// for days.
  final OnboardingWorkouts? workouts;

  /// Screen 9's morning and evening workout reminder switches, shown only
  /// when screen 5 made a plan. Called on each change with both switches'
  /// state; completes with whether the change is allowed (the app asks for
  /// notification permission when one is turned on). `false` puts the
  /// switch back off. Scheduling is the reminders' own (#295).
  final Future<bool> Function({required bool morning, required bool evening})?
  onWorkoutRemindersChosen;

  /// Screen 9's switches as stored, read when it shows (so coming back to
  /// it shows what was turned on). `null`, or an answer of `null`, shows
  /// both off.
  final Future<({bool morning, bool evening})?> Function()?
  onWorkoutRemindersRead;

  /// Screen 9's weekly promise, and screen 10's check-in (#512) and evening
  /// reminder (#403), or
  /// `null` where there are no promises: screen 9 is then "Your first week".
  final OnboardingPromise? promise;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flow = ref.watch(onboardingControllerProvider);
    return Scaffold(
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: OnboardingPage.maxWidth,
            ),
            // A screen's skeleton while the record is read (a local file:
            // usually too quick to show anything); see
            // docs/ux_practices.md, "Loading".
            child: SteadyLoading(
              loading: flow.isLoading,
              label: 'Loading where you left off',
              skeleton: const _OnboardingSkeleton(),
              child: switch (flow) {
                AsyncError() => _ReadFailed(
                  loading: flow.isLoading,
                  onTryAgain: () =>
                      ref.invalidate(onboardingControllerProvider),
                  onNotNow: () async {
                    await ref
                        .read(onboardingControllerProvider.notifier)
                        .leaveOnboarding();
                    // The record couldn't be read, so the screen isn't known.
                    if (context.mounted) onLeft(null);
                  },
                ),
                AsyncValue(:final value?) => _Flow(
                  flow: value,
                  onFinished: onFinished,
                  onLeft: onLeft,
                  onSourceChosen: onSourceChosen,
                  onHealthRequested: onHealthRequested,
                  onConsentRequested: onConsentRequested,
                  onStepShown: onStepShown,
                  workouts: workouts,
                  onWorkoutRemindersChosen: onWorkoutRemindersChosen,
                  onWorkoutRemindersRead: onWorkoutRemindersRead,
                  promise: promise,
                ),
                _ => null,
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// The flow once the record is read: the header that stays put, and the
/// current screen under it.
class _Flow extends ConsumerStatefulWidget {
  const _Flow({
    required this.flow,
    required this.onFinished,
    required this.onLeft,
    required this.onSourceChosen,
    required this.onHealthRequested,
    required this.onConsentRequested,
    required this.onStepShown,
    required this.workouts,
    required this.onWorkoutRemindersChosen,
    required this.onWorkoutRemindersRead,
    required this.promise,
  });

  final OnboardingPromise? promise;

  final OnboardingWorkouts? workouts;
  final Future<bool> Function({required bool morning, required bool evening})?
  onWorkoutRemindersChosen;
  final Future<({bool morning, bool evening})?> Function()?
  onWorkoutRemindersRead;
  final OnboardingFlowState flow;
  final void Function() onFinished;
  final void Function(OnboardingStep? at) onLeft;
  final void Function(String code) onSourceChosen;
  final Future<void> Function() onHealthRequested;
  final Future<bool> Function() onConsentRequested;
  final void Function(OnboardingStep step)? onStepShown;

  @override
  ConsumerState<_Flow> createState() => _FlowState();
}

class _FlowState extends ConsumerState<_Flow> {
  /// Screen transitions: a short fade and rise. None with reduced motion.
  static const _transition = Duration(milliseconds: 280);

  /// Set while waiting on the app (Apple Health, consent) or on finishing
  /// or leaving, so a second tap can't start a second one.
  bool _busy = false;

  OnboardingController get _controller =>
      ref.read(onboardingControllerProvider.notifier);

  OnboardingFlowState get _flow => widget.flow;

  /// Screen 5's starting point (Health's recorded types and the stored
  /// plan), read each time the screen comes up: Health's sheet may have
  /// just been answered.
  Future<WorkoutSetup>? _setup;

  /// Whether screen 5 made a plan, for screen 9's reminders. `null` until
  /// known.
  bool? _hasPlan;

  /// Whether the plan's last save failed: screen 5 says so and stays.
  bool _planSaveFailed = false;

  /// Whether the last save of screen 9's promise failed.
  bool _promiseSaveFailed = false;

  @override
  void initState() {
    super.initState();
    widget.onStepShown?.call(_flow.step);
    _loadSetupFor(_flow.step);
  }

  @override
  void didUpdateWidget(_Flow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.flow.step != _flow.step) {
      _planSaveFailed = false;
      _promiseSaveFailed = false;
      widget.onStepShown?.call(_flow.step);
      _loadSetupFor(_flow.step);
    }
  }

  Future<WorkoutSetup> _readSetup() async {
    try {
      return await widget.workouts!.load();
    } on Object catch (error, stack) {
      _report(error, stack, 'while reading the workout plan');
      return WorkoutSetup.empty;
    }
  }

  void _loadSetupFor(OnboardingStep step) {
    if (widget.workouts == null) return;
    if (step == OnboardingStep.week) {
      _setup = _readSetup();
    } else if ((step == OnboardingStep.firstWeek ||
            step == OnboardingStep.cairn) &&
        _hasPlan == null) {
      unawaited(
        _readSetup().then((setup) {
          if (mounted) setState(() => _hasPlan = !setup.plan.isEmpty);
        }),
      );
    }
  }

  /// Screen 9's promise: saved first, so a promise that couldn't be stored
  /// keeps the screen and says so.
  void _makePromise(OnboardingPromise promise, String text) => unawaited(
    _whileBusy(() async {
      var saved = false;
      try {
        saved = await promise.save(text);
      } on Object catch (error, stack) {
        _report(error, stack, 'while saving the promise');
      }
      if (!mounted) return;
      setState(() => _promiseSaveFailed = !saved);
      if (saved) _complete(OnboardingStep.firstWeek);
    }),
  );

  /// The workout reminders' switches, only when screen 5 made a plan.
  Widget? _workoutReminders() {
    final choose = widget.onWorkoutRemindersChosen;
    if (widget.workouts == null || !(_hasPlan ?? false) || choose == null) {
      return null;
    }
    return WorkoutReminderSwitches(
      onRemindersChosen: choose,
      onRemindersRead: widget.onWorkoutRemindersRead,
    );
  }

  void _answerWeek(
    WorkoutPlan plan,
    Map<String, String?> links,
    WeekendShape? weekends,
  ) => unawaited(
    _whileBusy(() async {
      try {
        await widget.workouts!.save(plan, links);
        _hasPlan = !plan.isEmpty;
        if (mounted) setState(() => _planSaveFailed = false);
      } on Object catch (error, stack) {
        _report(error, stack, 'while saving the workout plan');
        // Stay on screen 5 with the failure line, so nobody moves on
        // believing the plan was stored.
        if (mounted) setState(() => _planSaveFailed = true);
        return;
      }
      if (!mounted) return;
      // About me's activities come from the plan, so the coach's About me
      // stays in step.
      unawaited(
        _controller.answerYourWeek(
          activities: activitiesFromPlan(plan, links),
          weekends: weekends,
        ),
      );
    }),
  );

  Future<void> _whileBusy(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _back() {
    if (_flow.step.previous case final previous?) {
      unawaited(_controller.moveToOnboardingStep(previous));
    }
  }

  void _skip(OnboardingStep step) {
    // Screen 9 asks again whether there's a plan.
    if (step == OnboardingStep.week) _hasPlan = null;
    unawaited(_controller.skipOnboardingStep(step));
  }

  void _complete(OnboardingStep step) =>
      unawaited(_controller.completeOnboardingStep(step));

  void _leave() => unawaited(
    _whileBusy(() async {
      final at = _flow.step;
      await _controller.leaveOnboarding();
      if (mounted) widget.onLeft(at);
    }),
  );

  void _finish() => unawaited(
    _whileBusy(() async {
      await _controller.finishOnboarding();
      if (mounted) widget.onFinished();
    }),
  );

  void _chooseSource(OnboardingSource source) {
    widget.onSourceChosen(source.code);
    _complete(OnboardingStep.source);
  }

  void _connectHealth() => unawaited(
    _whileBusy(() async {
      try {
        await widget.onHealthRequested();
      } on Object catch (error, stack) {
        _report(error, stack, 'while asking for Apple Health');
      }
      if (mounted) _complete(OnboardingStep.health);
    }),
  );

  void _turnOnCoach(String note) => unawaited(
    _whileBusy(() async {
      var consentGiven = false;
      try {
        consentGiven = await widget.onConsentRequested();
      } on Object catch (error, stack) {
        _report(error, stack, "while asking for the coach's consent");
      }
      if (!mounted) return;
      unawaited(_controller.meetCoach(consentGiven: consentGiven, note: note));
    }),
  );

  static void _report(Object error, StackTrace stack, String context) =>
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'onboarding_presentation',
          context: ErrorDescription(context),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final step = _flow.step;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final last = step == OnboardingStep.cairn;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OnboardingHeader(
          cairn: last ? null : _flow.cairn,
          onBack: step.previous == null || _busy ? null : _back,
          onNotNow: last || _busy ? null : _leave,
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: reducedMotion ? Duration.zero : _transition,
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.03),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            ),
            child: KeyedSubtree(
              key: ValueKey<OnboardingStep>(step),
              child: _screen(step),
            ),
          ),
        ),
      ],
    );
  }

  Widget _screen(OnboardingStep step) {
    final saveFailed = _flow.saveFailure != null;
    final weekSaveFailed = saveFailed || _planSaveFailed;
    final aboutMe = _flow.aboutMe;
    final promise = widget.promise;
    return switch (step) {
      OnboardingStep.firstStone => FirstStoneScreen(
        placed: _flow.stones[step] == OnboardingStone.placed,
        saveFailed: saveFailed,
        onPlaced: _controller.placeFirstStone,
        onContinue: () => _complete(step),
        onSkip: () => _skip(step),
      ),
      OnboardingStep.tracking => SingleChoiceScreen<FoodTracking>(
        title: OnboardingCopy.trackingTitle,
        reason: OnboardingCopy.trackingReason,
        options: FoodTracking.values,
        label: OnboardingCopy.tracking,
        initial: aboutMe.tracking,
        saveFailed: saveFailed,
        onAnswer: (tracking) =>
            unawaited(_controller.answerFoodTracking(tracking)),
        onSkip: () => _skip(step),
      ),
      OnboardingStep.source => SingleChoiceScreen<OnboardingSource>(
        title: OnboardingCopy.sourceTitle,
        reason: OnboardingCopy.sourceReason,
        options: OnboardingSource.values,
        label: (source) => source.label,
        // Never stored, so never filled in.
        initial: null,
        saveFailed: saveFailed,
        onAnswer: _chooseSource,
        onSkip: () => _skip(step),
      ),
      OnboardingStep.health => HealthScreen(
        busy: _busy,
        saveFailed: saveFailed,
        onConnect: _connectHealth,
        onSkip: () => _skip(step),
      ),
      OnboardingStep.week when widget.workouts != null => WorkoutWeekScreen(
        setup: _setup ??= _readSetup(),
        initial: aboutMe,
        busy: _busy,
        saveFailed: weekSaveFailed,
        onAnswer: _answerWeek,
        onSkip: () => _skip(step),
      ),
      OnboardingStep.week => WeekScreen(
        initial: aboutMe,
        saveFailed: saveFailed,
        onAnswer: (activities, weekends) => unawaited(
          _controller.answerYourWeek(
            activities: activities,
            weekends: weekends,
          ),
        ),
        onSkip: () => _skip(step),
      ),
      OnboardingStep.hardParts => HardPartsScreen(
        initial: aboutMe.hardParts,
        saveFailed: saveFailed,
        onAnswer: (parts) => unawaited(_controller.answerHardParts(parts)),
        onSkip: () => _skip(step),
      ),
      OnboardingStep.voice => VoiceScreen(
        initial: aboutMe.voice,
        saveFailed: saveFailed,
        onAnswer: (voice) => unawaited(_controller.chooseCoachVoice(voice)),
        onSkip: () => _skip(step),
      ),
      OnboardingStep.meetCoach => MeetCoachScreen(
        initialNote: aboutMe.note,
        busy: _busy,
        saveFailed: saveFailed,
        onTurnOn: _turnOnCoach,
        onSkip: () => _skip(step),
      ),
      OnboardingStep.firstWeek when promise != null => PromiseScreen(
        promise: promise,
        busy: _busy,
        saveFailed: saveFailed || _promiseSaveFailed,
        onAnswer: (text) => _makePromise(promise, text),
        onSkip: () => _skip(step),
      ),
      OnboardingStep.firstWeek => FirstWeekScreen(
        suggestions: firstWeekSuggestions(aboutMe),
        saveFailed: saveFailed,
        onContinue: () => _complete(step),
        workoutReminders: _workoutReminders(),
      ),
      OnboardingStep.cairn when promise?.reminder != null =>
        CairnReminderScreen(
          stones: _flow.cairn,
          reminder: promise!.reminder!,
          checkIn: promise.checkIn,
          readPromise: promise.load,
          busy: _busy,
          saveFailed: saveFailed,
          onFinish: _finish,
          workoutReminders: _workoutReminders(),
        ),
      OnboardingStep.cairn => CairnScreen(
        stones: _flow.cairn,
        busy: _busy,
        saveFailed: saveFailed,
        onFinish: _finish,
      ),
    };
  }
}

/// The stored answers couldn't be read: try again, or leave.
///
/// "Not now" runs once: further taps are ignored, and both buttons are
/// off, until it's done.
class _ReadFailed extends StatefulWidget {
  const _ReadFailed({
    required this.loading,
    required this.onTryAgain,
    required this.onNotNow,
  });

  final bool loading;
  final VoidCallback onTryAgain;
  final Future<void> Function() onNotNow;

  @override
  State<_ReadFailed> createState() => _ReadFailedState();
}

class _ReadFailedState extends State<_ReadFailed> {
  bool _leaving = false;

  Future<void> _leave() async {
    if (_leaving) return;
    setState(() => _leaving = true);
    try {
      await widget.onNotNow();
    } finally {
      if (mounted) setState(() => _leaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = widget.loading || _leaving;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OnboardingHeader(
          onBack: null,
          onNotNow: busy ? null : () => unawaited(_leave()),
        ),
        Expanded(
          child: OnboardingPage(
            key: const Key('onboardingReadFailed'),
            title: OnboardingCopy.readFailed,
            body: const SizedBox.shrink(),
            primaryLabel: OnboardingCopy.tryAgain,
            onPrimary: busy ? null : widget.onTryAgain,
          ),
        ),
      ],
    );
  }
}

/// An onboarding screen's skeleton: the header's line, a tall block where
/// the screen's picture sits, the title and body lines, and the button.
class _OnboardingSkeleton extends StatelessWidget {
  const _OnboardingSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(24, 16, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SteadySkeleton.line(widthFactor: 0.3, height: 10),
          SizedBox(height: 32),
          SteadySkeleton.box(height: 180),
          SizedBox(height: 28),
          SteadySkeleton.line(widthFactor: 0.8, height: 22),
          SizedBox(height: 16),
          SteadySkeleton.line(widthFactor: 0.92),
          SizedBox(height: 10),
          SteadySkeleton.line(widthFactor: 0.7),
          Spacer(),
          SteadySkeleton.box(height: 52),
        ],
      ),
    );
  }
}
