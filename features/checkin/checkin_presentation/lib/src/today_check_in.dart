import 'dart:async';
import 'dart:math' as math;

import 'package:checkin_domain/checkin_domain.dart';
import 'package:checkin_presentation/src/check_in_controller.dart';
import 'package:checkin_presentation/src/check_in_format.dart';
import 'package:checkin_presentation/src/check_in_line.dart';
import 'package:checkin_presentation/src/check_in_tortoise.dart';
import 'package:checkin_presentation/src/date_labels.dart';
import 'package:checkin_presentation/src/last_week_stack.dart';
import 'package:checkin_presentation/src/promise_editor.dart';
import 'package:checkin_presentation/src/providers.dart';
import 'package:checkin_presentation/src/week_card_controller.dart';
import 'package:checkin_presentation/src/week_card_data.dart';
import 'package:checkin_presentation/src/week_promise_controller.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// The top of Today (#492): the day's question over a landscape where the
/// week's boulders stand, with Charles and the quote of the day beside them,
/// and the three answers on the ground below. The one place on Today to
/// check in.
///
/// Answered, the boulder lands, Charles is glad you came ([CheckInTortoise]),
/// and a line of his ([checkInLine]) with Change takes the buttons' place.
/// Both are the same for every answer.
///
/// **Charles follows the day (#518)**, by the clock and not by the app's dark
/// look: asleep from 9 PM to 6 AM ([isCharlesNight]), with a stretch the first
/// time Today is up in a morning ([MorningStretch]). He changes at 9 PM and
/// 6 AM with Today open, and on the way back to the app.
///
/// **While the week is empty (#520)** he's turned to today's place, curious.
/// The first check-in ends it.
///
/// **With the weekly promise (#398)** ([promiseSupportAvailableProvider]) the
/// promise is under the question, and the first answer is Kept it. With none,
/// there's a link to make one, or keep last week's.
///
/// **On a new week** the ground is empty but for today's place. With
/// [onLastWeekRequested], last week's finished stack stands on the far hill,
/// and opens its recap.
///
/// The boulders scale down on a short screen and with large text, so the
/// words never have to.
///
/// Logging fires the CheckInLogged / CheckInPartial / CheckInSkipped domain
/// event (`CheckInController.logCheckIn`), re-reads the week and calls
/// [onCheckInCompleted]. Knows nothing about routing (CLAUDE.md §5).
///
/// Spans the screen, and starts at its top edge: [header] clears the status
/// bar.
class TodayCheckIn extends ConsumerStatefulWidget {
  /// Creates the scene for [date] and the week it falls in.
  const TodayCheckIn({
    required this.date,
    this.header,
    this.quote,
    this.quoteAuthor,
    this.onShare,
    this.onCheckInCompleted,
    this.offerPromiseReminder = false,
    this.onPromiseReminderRequested,
    this.onLastWeekRequested,
    this.maxWidth = double.infinity,
    super.key,
  });

  /// How long the boulder and Charles's reaction take after a saved
  /// check-in.
  static const Duration reaction = CheckInTortoise.duration;

  /// [reaction] with Reduce Motion on: his happy face, held still.
  static const Duration stillReaction = CheckInTortoise.stillDuration;

  /// Today (any time of day; normalized to midnight).
  final DateTime date;

  /// The screen's header, over the sky, or `null` for none.
  final Widget? header;

  /// The quote of the day, or `null` for none. The app layer picks it
  /// (checkin never knows where quotes come from).
  final String? quote;

  /// Who said [quote], shown under it.
  final String? quoteAuthor;

  /// "Share this week" tapped, or `null` for no such link. An empty week has
  /// none either.
  final VoidCallback? onShare;

  /// Called once after a check-in is logged successfully.
  final VoidCallback? onCheckInCompleted;

  /// Whether the promise editor offers to turn the reminder on.
  final bool offerPromiseReminder;

  /// The person made a promise with "Remind me each evening" on.
  final VoidCallback? onPromiseReminderRequested;

  /// Last week's stack on the hill tapped, or `null` for no stack there. The
  /// app passes it only while there's a recap to open.
  final VoidCallback? onLastWeekRequested;

  /// The most width the words and boulders take. The landscape takes it all.
  final double maxWidth;

  @override
  ConsumerState<TodayCheckIn> createState() => _TodayCheckInState();
}

class _TodayCheckInState extends ConsumerState<TodayCheckIn> {
  int _dances = 0;
  int _stretches = 0;
  bool _changing = false;

  /// Set for the next 9 PM or 6 AM.
  Timer? _turn;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _lookAtClock);
    _waitForTurn();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Today can be built under another tab or screen: it isn't open then.
    if (TickerMode.valuesOf(context).enabled) _stretchIfMorning();
  }

  @override
  void dispose() {
    _turn?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  DateTime _now() => ref.read(checkInClockProvider)().toLocal();

  /// Reads the clock again: he may have to wake up or fall asleep, and what
  /// he says changes with him.
  void _lookAtClock() {
    setState(() {});
    _waitForTurn();
    if (TickerMode.valuesOf(context).enabled) _stretchIfMorning();
  }

  void _waitForTurn() {
    final now = _now();
    final next = [
      DateTime(now.year, now.month, now.day, charlesWakesAt),
      DateTime(now.year, now.month, now.day, charlesSleepsAt),
      DateTime(now.year, now.month, now.day + 1, charlesWakesAt),
    ].firstWhere((at) => at.isAfter(now));
    _turn?.cancel();
    _turn = Timer(next.difference(now), _lookAtClock);
  }

  /// Asleep at night, whatever the week. Otherwise curious while the week has
  /// no boulders and today isn't answered (#520), and calm.
  CharlesMood _moodOf(
    AsyncValue<WeekCardData> week,
    AsyncValue<CheckInStatus?> checkIn,
  ) {
    if (isCharlesNight(_now())) return CharlesMood.asleep;
    final emptyWeek =
        week.value?.days.every((day) => day.status == null) ?? false;
    final unanswered = checkIn.hasValue && checkIn.value == null;
    return emptyWeek && unanswered ? CharlesMood.curious : CharlesMood.calm;
  }

  void _stretchIfMorning() {
    if (MediaQuery.disableAnimationsOf(context)) return;
    // After the frame: asking changes a provider.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          !ref.read(morningStretchProvider.notifier).stretchNow(_now())) {
        return;
      }
      setState(() => _stretches++);
    });
  }

  Future<void> _log(DateTime day, CheckInStatus status) async {
    final provider = checkInControllerProvider(day);
    await ref.read(provider.notifier).logCheckIn(status);
    if (!mounted) return;
    if (ref.read(provider) is AsyncData<CheckInStatus?>) {
      ref.invalidate(weekCardControllerProvider(weekCardStart(day)));
      setState(() {
        _dances++;
        _changing = false;
      });
      widget.onCheckInCompleted?.call();
    }
  }

  @override
  void didUpdateWidget(TodayCheckIn oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A new day has nothing to change yet.
    if (widget.date != oldWidget.date) _changing = false;
  }

  Future<void> _editPromise(
    DateTime weekStart, {
    String? initial,
    String? previous,
  }) async {
    final draft = await showPromiseEditor(
      context,
      initial: initial,
      previous: previous,
      offerReminder: widget.offerPromiseReminder,
    );
    if (draft == null || !mounted) return;
    await ref
        .read(weekPromiseControllerProvider(weekStart).notifier)
        .makeWeekPromise(draft.text);
    if (draft.remind && mounted) widget.onPromiseReminderRequested?.call();
  }

  /// How much of the mockup's size the boulders get: all of it on a screen
  /// 844 px tall, less on a shorter one and with larger text.
  static double _fitOf(BuildContext context, double textScale) {
    final room = MediaQuery.sizeOf(context).height - 509;
    return (room / 335 / math.max(1, textScale)).clamp(.55, 1);
  }

  static Widget _inset(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: SteadyFlatSections.margin),
    child: child,
  );

  Widget _narrow(Widget child) => Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: widget.maxWidth),
      child: child,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final d = widget.date;
    final day = DateTime(d.year, d.month, d.day);
    final weekStart = weekCardStart(day);
    final checkIn = ref.watch(checkInControllerProvider(day));
    final week = ref.watch(weekCardControllerProvider(weekStart));
    final promises = ref.watch(promiseSupportAvailableProvider)
        ? ref.watch(weekPromiseControllerProvider(weekStart)).value
        : null;
    final promise = promises?.current?.text;

    final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final fit = _fitOf(context, textScale);
    // The quote doesn't fit beside the boulders then: it goes under the
    // answers, so they stay near the top.
    final largeText = textScale > 1.15;
    final quote = switch (widget.quote) {
      final words? => _Quote(quote: words, author: widget.quoteAuthor),
      null => null,
    };
    final lastWeek = widget.onLastWeekRequested;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SteadyLandscape(
          hillHeight: lastWeek == null
              ? SteadyLandscape.lowHill
              : SteadyLandscape.highHill * fit,
          child: _narrow(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ?widget.header,
                _inset(
                  _Question(
                    newWeek: day == weekStart && checkIn.value == null,
                    promise: promise,
                    onEditPromise: () =>
                        unawaited(_editPromise(weekStart, initial: promise)),
                    onMakePromise: promises == null
                        ? null
                        : () => unawaited(
                            _editPromise(
                              weekStart,
                              previous: promises.previous?.text,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 20),
                _inset(
                  _Scene(
                    week: week,
                    checkIn: checkIn,
                    day: day,
                    promised: promise != null,
                    quote: largeText ? null : quote,
                    dances: _dances,
                    stretches: _stretches,
                    mood: _moodOf(week, checkIn),
                    fit: fit,
                    onLastWeekRequested: lastWeek,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _narrow(
          _inset(
            _Answers(
              day: day,
              newWeek: day == weekStart,
              checkIn: checkIn,
              promised: promise != null,
              changing: _changing,
              onChange: () => setState(() => _changing = true),
              onAnswer: (status) => unawaited(_log(day, status)),
              // An empty week has nothing to share.
              onShare:
                  checkIn.value != null ||
                      (week.value?.days.any((d) => d.status != null) ?? false)
                  ? widget.onShare
                  : null,
            ),
          ),
        ),
        if (largeText && quote != null) ...[
          const SizedBox(height: 16),
          _narrow(_inset(quote)),
        ],
      ],
    );
  }
}

/// The question, and the promise it's about.
class _Question extends StatelessWidget {
  const _Question({
    required this.newWeek,
    required this.promise,
    required this.onEditPromise,
    required this.onMakePromise,
  });

  /// Whether it's the week's first day, with no answer yet.
  final bool newWeek;
  final String? promise;
  final VoidCallback onEditPromise;

  /// `null` where there's no promise to make.
  final VoidCallback? onMakePromise;

  @override
  Widget build(BuildContext context) {
    final promise = this.promise;
    final make = onMakePromise;
    final body = context.steadyType.body.copyWith(fontSize: 16, height: 1.35);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            'How did today go?',
            key: const Key('todayQuestion'),
            style: context.steadyType.headline.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 6),
        if (promise != null)
          Row(
            spacing: 12,
            children: [
              Flexible(
                child: Text(
                  'Your promise: $promise',
                  key: const Key('weekPromise'),
                  style: body,
                ),
              ),
              SteadyLink(
                'Edit',
                key: const Key('promiseEdit'),
                onPressed: onEditPromise,
              ),
            ],
          )
        else ...[
          if (make != null)
            SteadyLink(
              PromiseCopy.make,
              key: const Key('promiseMake'),
              onPressed: make,
            ),
        ],
      ],
    );
  }
}

/// The boulders on the left, and Charles under his quote on the right.
class _Scene extends ConsumerWidget {
  const _Scene({
    required this.week,
    required this.checkIn,
    required this.day,
    required this.promised,
    required this.quote,
    required this.dances,
    required this.stretches,
    required this.mood,
    required this.fit,
    required this.onLastWeekRequested,
  });

  final AsyncValue<WeekCardData> week;
  final AsyncValue<CheckInStatus?> checkIn;
  final DateTime day;
  final bool promised;
  final Widget? quote;
  final int dances;
  final int stretches;
  final CharlesMood mood;
  final double fit;
  final VoidCallback? onLastWeekRequested;

  /// The mockup's boulders are wider and taller than the cairn's elsewhere.
  static const _scale = landscapeCairnScale;

  static const double _tortoise = 76;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final friday = weekCardStart(day);
    final scale = _scale * fit;
    final height = CairnWeek.stackHeight * scale.height;

    final stack = SizedBox(
      width: 160 * fit,
      height: height,
      child: SteadyLoading(
        loading: week.isLoading || checkIn.isLoading,
        label: 'Loading your week',
        skeleton: const SizedBox.expand(),
        child: switch (week) {
          AsyncValue(:final error?) => Align(
            alignment: Alignment.bottomLeft,
            child: Text(
              error is Failure
                  ? "Couldn't load this week: ${error.message}"
                  : "Couldn't load this week.",
              style: context.steadyType.body,
            ),
          ),
          AsyncValue(:final value?) => _cairn(ref, value, scale),
          _ => null,
        },
      ),
    );

    return Stack(
      children: [
        if (onLastWeekRequested case final open?)
          Positioned(
            left: 0,
            // Its foot, a little into the hill.
            bottom: SteadyLandscape.highHill * fit - 2,
            child: LastWeekStack(
              key: const Key('todayLastWeek'),
              weekStart: DateTime(friday.year, friday.month, friday.day - 7),
              fit: fit,
              onPressed: open,
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: 28,
          children: [
            stack,
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ?quote,
                  Transform.translate(
                    offset: const Offset(0, 6),
                    child: CheckInTortoise(
                      dances: dances,
                      stretches: stretches,
                      mood: mood,
                      idles: ref.watch(charlesIdlesProvider),
                      height: _tortoise,
                      stones: 0,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _cairn(WidgetRef ref, WeekCardData data, Size scale) {
    // The day's own controller is the fresher source: it changes the moment
    // a check-in is saved, before the week is read again.
    final saved = checkIn.value;
    return CairnWeek(
      key: const Key('checkInCairn'),
      days: [
        for (final d in data.days)
          CairnDay(
            label: weekdayLetter(d.date),
            fullName: fullWeekday(d.date),
            status: d.date == day && checkIn.hasValue
                ? (saved == null ? null : loggingStatusFor(saved))
                : d.status,
            isToday: d.date == day,
          ),
      ],
      width: 160 * fit,
      seed: boulderSeed(data.days.first.date),
      promised: promised,
      letters: false,
      scale: scale,
    );
  }
}

/// The quote of the day, and who said it.
class _Quote extends StatelessWidget {
  const _Quote({required this.quote, required this.author});

  final String quote;
  final String? author;

  @override
  Widget build(BuildContext context) {
    final body = context.steadyType.body.copyWith(fontSize: 16, height: 1.35);
    return Semantics(
      label: author == null ? quote : '$quote $author',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 2,
        children: [
          Text(
            '\u201c$quote\u201d',
            key: const Key('todayQuote'),
            style: body.copyWith(color: context.steadyColors.textPrimary),
          ),
          if (author case final author?)
            Text(
              author,
              key: const Key('todayQuoteAuthor'),
              style: body.copyWith(fontSize: 14),
            ),
        ],
      ),
    );
  }
}

/// The three answers, or, once there's one, a line with Change.
class _Answers extends ConsumerWidget {
  const _Answers({
    required this.day,
    required this.newWeek,
    required this.checkIn,
    required this.promised,
    required this.changing,
    required this.onChange,
    required this.onAnswer,
    required this.onShare,
  });

  final DateTime day;

  /// Whether [day] is the week's first.
  final bool newWeek;
  final AsyncValue<CheckInStatus?> checkIn;
  final bool promised;
  final bool changing;
  final VoidCallback onChange;
  final ValueChanged<CheckInStatus> onAnswer;
  final VoidCallback? onShare;

  /// The buttons' place, kept while the first read is on its way.
  static const double _buttonsHeight = 54 + 8 + 44;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final answered = checkIn.value != null && !changing;
    final share = onShare;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!checkIn.hasValue && !checkIn.hasError)
          const SizedBox(height: _buttonsHeight)
        else if (answered)
          SteadySectionTitle(
            checkInLine(
              day,
              now: ref.read(checkInClockProvider)().toLocal(),
              newWeek: newWeek,
            ),
            key: const Key('todayAnswered'),
            trailing: SteadyLink(
              'Change',
              key: const Key('checkInChange'),
              atEnd: true,
              onPressed: onChange,
            ),
          )
        else
          _buttons(context),
        if (checkIn case AsyncError(:final error))
          Text(
            error is Failure
                ? 'Something went wrong: ${error.message}'
                : 'Something went wrong',
            style: context.steadyType.body,
          ),
        if (share != null)
          Align(
            alignment: Alignment.centerLeft,
            child: SteadyLink(
              'Share this week',
              key: const Key('cairnWeekShareButton'),
              onPressed: share,
            ),
          ),
      ],
    );
  }

  Widget _buttons(BuildContext context) {
    final style = context.steadyType.body.copyWith(
      fontSize: 16,
      height: 1.3,
      fontWeight: FontWeight.w600,
    );
    Widget button(CheckInStatus status) {
      final label = checkInLabel(status, promised: promised);
      final key = Key('checkInButton_${status.name}');
      final onPressed = checkIn.isLoading ? null : () => onAnswer(status);
      final colors = context.steadyColors;
      Text words(Color color) => Text(
        label,
        textAlign: TextAlign.center,
        style: style.copyWith(color: color),
      );
      return Semantics(
        // Read out while changing an answer: which one it is now.
        selected: changing && checkIn.value == status ? true : null,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: status == CheckInStatus.skipped ? 44 : 54,
          ),
          child: switch (status) {
            CheckInStatus.logged => PrimaryButton(
              key: key,
              onPressed: onPressed,
              alignment: Alignment.center,
              child: words(colors.onAccent),
            ),
            CheckInStatus.partial => SecondaryButton(
              key: key,
              onPressed: onPressed,
              alignment: Alignment.center,
              child: words(colors.textPrimary),
            ),
            CheckInStatus.skipped => GhostButton(
              key: key,
              onPressed: onPressed,
              alignment: Alignment.center,
              child: words(colors.textSecondary),
            ),
          },
        ),
      );
    }

    // Side by side while the words fit on one line each.
    final stacked = MediaQuery.textScalerOf(context).scale(16) > 24;
    final first = button(CheckInStatus.logged);
    final second = button(CheckInStatus.partial);
    return Column(
      key: const Key('checkInPicker'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (stacked) ...[
          first,
          second,
        ] else
          Row(
            spacing: 10,
            children: [
              Expanded(child: first),
              Expanded(child: second),
            ],
          ),
        button(CheckInStatus.skipped),
      ],
    );
  }
}
