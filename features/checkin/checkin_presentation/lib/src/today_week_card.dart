import 'dart:async';

import 'package:checkin_domain/checkin_domain.dart';
import 'package:checkin_presentation/src/cairn_week_card.dart';
import 'package:checkin_presentation/src/check_in_controller.dart';
import 'package:checkin_presentation/src/check_in_format.dart';
import 'package:checkin_presentation/src/check_in_tortoise.dart';
import 'package:checkin_presentation/src/promise_editor.dart';
import 'package:checkin_presentation/src/providers.dart';
import 'package:checkin_presentation/src/week_card_controller.dart';
import 'package:checkin_presentation/src/week_card_data.dart';
import 'package:checkin_presentation/src/week_promise_controller.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Today's week card: the one place to check in. Charles stands on the
/// card's top edge, on the left, asking how the day went (the [greeting]
/// and the question are his, with no box). Tonight's stone in the cairn is
/// the button: tapping it opens Went well / Partly / Not today inside the card,
/// and a pick logs the check-in, closes the picker and drops the stone.
/// Under the cairn, a smaller Share button and the week's counts of days
/// that went well and partly.
///
/// **With the weekly promise (#398)** ([promiseSupportAvailableProvider]) the
/// card shows this week's promise, and the check-in answers it (Kept it /
/// Partly / Not today, stored as the same three statuses). With no promise it
/// offers to make one, or keep last week's, and asks how the day went.
///
/// It replaces the separate check-in card on Today; the check-in screen
/// (`CheckInModule`) keeps `CheckInCard` and `CairnWeekCard`.
///
/// Logging fires the CheckInLogged / CheckInPartial / CheckInSkipped domain
/// event (`CheckInController.logCheckIn`), re-reads the week, makes Charles
/// shimmy and calls [onCheckInCompleted]. Knows nothing about routing
/// (CLAUDE.md §5).
class TodayWeekCard extends ConsumerStatefulWidget {
  /// Creates the card for the week [date] falls in.
  const TodayWeekCard({
    required this.date,
    required this.greeting,
    this.quote,
    this.quoteAuthor,
    this.signOff,
    this.liveCaloriesEaten = const {},
    this.addedCaloriesEaten = const {},
    this.onShare,
    this.onCheckInCompleted,
    this.offerPromiseReminder = false,
    this.onPromiseReminderRequested,
    this.onShareLastWeek,
    this.recap,
    super.key,
  });

  /// How long the stone and Charles's shimmy take after a saved check-in.
  static const Duration shimmy = CheckInTortoise.duration;

  /// The way into last week's recap (#456), right below the cairn, or `null`
  /// for none. The app passes it, only while there's a recap to open.
  final Widget? recap;

  /// "Share last week" tapped, beside last week's promise on a new week, or
  /// `null` for no such button.
  final VoidCallback? onShareLastWeek;

  /// Whether the promise editor offers to turn the reminder on.
  final bool offerPromiseReminder;

  /// The person made a promise with "Remind me each evening" on.
  final VoidCallback? onPromiseReminderRequested;

  /// Today (any time of day; normalized to midnight).
  final DateTime date;

  /// Charles's greeting, e.g. "Good afternoon".
  final String greeting;

  /// The quote of the day Charles says first, or `null` for none. The app
  /// layer picks it (checkin never knows where quotes come from).
  final String? quote;

  /// Who said [quote], shown under it.
  final String? quoteAuthor;

  /// Charles's closing line once tonight's check-in is saved, e.g.
  /// "Steadily stacking days.", or `null` for none.
  final String? signOff;

  /// Calories eaten from a live source, as in [CairnWeekCard].
  final Map<DateTime, int> liveCaloriesEaten;

  /// Calories eaten added to the day's value, as in [CairnWeekCard].
  final Map<DateTime, int> addedCaloriesEaten;

  /// "Share" tapped, or `null` for no Share button.
  final VoidCallback? onShare;

  /// Called once after a check-in is logged successfully.
  final VoidCallback? onCheckInCompleted;

  @override
  ConsumerState<TodayWeekCard> createState() => _TodayWeekCardState();
}

class _TodayWeekCardState extends ConsumerState<TodayWeekCard> {
  int _dances = 0;
  bool _pickerOpen = false;

  Future<void> _log(DateTime day, CheckInStatus status) async {
    final provider = checkInControllerProvider(day);
    await ref.read(provider.notifier).logCheckIn(status);
    if (!mounted) return;
    if (ref.read(provider) is AsyncData<CheckInStatus?>) {
      ref.invalidate(weekCardControllerProvider(weekCardStart(day)));
      setState(() {
        _dances++;
        _pickerOpen = false;
      });
      widget.onCheckInCompleted?.call();
    }
  }

  static DateTime _previousWeek(DateTime weekStart) => DateTime(
    weekStart.year,
    weekStart.month,
    weekStart.day - DateTime.daysPerWeek,
  );

  /// How many days the promise of the week starting [weekStart] was kept; 0
  /// until it's read.
  int _keptDays(DateTime weekStart) =>
      ref
          .watch(weekCardControllerProvider(weekStart))
          .value
          ?.days
          .where((d) => d.status == LoggingStatus.logged)
          .length ??
      0;

  Future<void> _savePromise(DateTime weekStart, String text) => ref
      .read(weekPromiseControllerProvider(weekStart).notifier)
      .makeWeekPromise(text);

  Future<void> _editPromise(DateTime weekStart, String? initial) async {
    final draft = await showPromiseEditor(
      context,
      initial: initial,
      offerReminder: widget.offerPromiseReminder,
    );
    if (draft == null || !mounted) return;
    await _savePromise(weekStart, draft.text);
    if (draft.remind && mounted) widget.onPromiseReminderRequested?.call();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.date;
    final day = DateTime(d.year, d.month, d.day);
    final checkIn = ref.watch(checkInControllerProvider(day));
    final weekStart = weekCardStart(day);
    final week = ref.watch(weekCardControllerProvider(weekStart));
    final today = ref.watch(checkInTodayProvider);
    final current = checkIn.value;
    final promises = ref.watch(promiseSupportAvailableProvider)
        ? ref.watch(weekPromiseControllerProvider(weekStart)).value
        : null;
    final promise = promises?.current;
    final ask = current != null
        ? 'Thanks, that’s tonight’s stone.'
        : promise != null
        ? 'Did you keep your promise today? Tap tonight’s stone.'
        : 'How did today go? Tap tonight’s stone.';

    final body = switch (week) {
      AsyncValue(:final error?) => Text(
        error is Failure
            ? "Couldn't load this week: ${error.message}"
            : "Couldn't load this week.",
        textAlign: TextAlign.center,
        style: context.steadyType.body,
      ),
      AsyncValue(:final value?) => CairnWeekSummary(
        data: value,
        today: today,
        day: day,
        dayStatus: checkIn.hasValue
            ? (value: current == null ? null : loggingStatusFor(current))
            : null,
        liveCaloriesEaten: widget.liveCaloriesEaten,
        addedCaloriesEaten: widget.addedCaloriesEaten,
        compactLegend: true,
        promised: promise != null,
        onTodayPressed: checkIn.isLoading
            ? null
            : () => setState(() => _pickerOpen = !_pickerOpen),
        below: (days) => _below(days, current, checkIn, promise != null),
      ),
      _ => const SizedBox(height: 160),
    };

    final quote = widget.quote;
    final signOff = widget.signOff;
    final card = GlassCard(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 16),
      child: SteadyLoading(
        loading: week.isLoading || checkIn.isLoading,
        label: 'Loading your week',
        barOffset: SteadyLoading.barOffsetInPadding(16),
        skeleton: const SizedBox(height: 160),
        child: week.isLoading && !week.hasValue
            ? null
            : promises == null
            ? body
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 14,
                children: [
                  if (promise != null)
                    _ThisWeek(
                      text: promise.text,
                      onEdit: () =>
                          unawaited(_editPromise(weekStart, promise.text)),
                    )
                  else
                    _MakePromise(
                      previous: promises.previous?.text,
                      kept: promises.previous == null
                          ? 0
                          : _keptDays(_previousWeek(weekStart)),
                      onShare: widget.onShareLastWeek,
                      onMake: () => unawaited(_editPromise(weekStart, null)),
                      onKeep: (text) =>
                          unawaited(_savePromise(weekStart, text)),
                    ),
                  body,
                ],
              ),
      ),
    );
    // Charles and his words sit above the card, his feet on its top edge.
    // The words are two parts (the quote, then the question) and can run
    // taller than Charles, so the header sizes itself and the card is
    // placed under it, overlapping by his feet.
    final header = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 10,
        children: [
          CheckInTortoise(dances: _dances),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    '${widget.greeting}!',
                    key: const Key('todayGreeting'),
                    style: context.steadyType.cardTitle,
                  ),
                  if (quote != null) ...[
                    const SizedBox(height: 4),
                    Semantics(
                      label: widget.quoteAuthor == null
                          ? quote
                          : '$quote ${widget.quoteAuthor}',
                      excludeSemantics: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '\u201c$quote\u201d',
                            key: const Key('todayQuote'),
                            style: context.steadyType.body.copyWith(
                              fontStyle: FontStyle.italic,
                              height: 1.3,
                              color: context.steadyColors.textPrimary,
                            ),
                          ),
                          if (widget.quoteAuthor case final author?)
                            Text(
                              author,
                              key: const Key('todayQuoteAuthor'),
                              style: context.steadyType.body.copyWith(
                                fontSize: 12,
                                height: 1.3,
                                color: context.steadyColors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Container(
                      height: 1,
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      color: const Color.fromRGBO(255, 255, 255, 0.10),
                    ),
                  ],
                  Text(
                    ask,
                    key: const Key('charlesAsk'),
                    style: context.steadyType.body,
                  ),
                  if (current != null && signOff != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        signOff,
                        key: const Key('charlesSignOff'),
                        style: context.steadyType.body.copyWith(
                          fontWeight: FontWeight.w600,
                          color: context.steadyColors.accentTealHover,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    // Laid out bottom-to-top so the header paints over the card; the
    // header is then moved down by his feet's inset (paint only), which
    // puts them on the card's top edge.
    return Column(
      verticalDirection: VerticalDirection.up,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        card,
        Transform.translate(
          offset: const Offset(0, CheckInTortoise.feetInset),
          child: header,
        ),
      ],
    );
  }

  Widget _below(
    List<CairnDay> days,
    CheckInStatus? current,
    AsyncValue<CheckInStatus?> checkIn,
    bool promised,
  ) {
    final logged = days.where((x) => x.status == LoggingStatus.logged).length;
    final partial = days.where((x) => x.status == LoggingStatus.partial).length;
    final share = widget.onShare;
    final day = DateTime(widget.date.year, widget.date.month, widget.date.day);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (_pickerOpen)
          Row(
            key: const Key('checkInPicker'),
            spacing: 8,
            children: [
              for (final status in CheckInStatus.values)
                Expanded(
                  child: StatusOptionTile(
                    key: Key('checkInButton_${status.name}'),
                    status: loggingStatusFor(status),
                    label: checkInLabel(status, promised: promised),
                    selected: current == status,
                    onPressed: checkIn.isLoading
                        ? null
                        : () => unawaited(_log(day, status)),
                  ),
                ),
            ],
          ),
        if (checkIn case AsyncError(:final error))
          Text(
            error is Failure
                ? 'Something went wrong: ${error.message}'
                : 'Something went wrong',
            style: context.steadyType.body,
          ),
        ?widget.recap,
        Row(
          spacing: 8,
          children: [
            if (share != null)
              SizedBox(
                height: 44,
                child: OutlineButton(
                  key: const Key('cairnWeekShareButton'),
                  onPressed: share,
                  leading: const Icon(LucideIcons.share, size: 16),
                  child: const Text('Share'),
                ),
              ),
            _Count(
              key: const Key('countLogged'),
              count: logged,
              label: promised ? 'kept' : 'went well',
              tinted: true,
            ),
            _Count(
              key: const Key('countPartial'),
              count: partial,
              label: 'partly',
              tinted: false,
            ),
          ],
        ),
      ],
    );
  }
}

/// "3 went well": the number first and bold, in a quiet pill.
class _Count extends StatelessWidget {
  const _Count({
    required this.count,
    required this.label,
    required this.tinted,
    super.key,
  });

  final int count;
  final String label;
  final bool tinted;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$count $label',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tinted
              ? context.steadyColors.accentTealTint(0.14)
              : const Color.fromRGBO(255, 255, 255, 0.06),
          borderRadius: BorderRadius.circular(SteadyRadii.pill),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$count',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: context.steadyColors.textPrimary,
                  ),
                ),
                TextSpan(text: ' $label'),
              ],
            ),
            style: TextStyle(
              fontFamilyFallback: SteadyType.fontFamilyFallback,
              fontSize: 13,
              color: context.steadyColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

/// This week's promise, with Edit.
class _ThisWeek extends StatelessWidget {
  const _ThisWeek({required this.text, required this.onEdit});

  final String text;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 10,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Text('THIS WEEK I PROMISE', style: context.steadyType.eyebrow),
            Text(
              text,
              key: const Key('weekPromise'),
              style: context.steadyType.cardTitle,
            ),
          ],
        ),
      ),
      GhostButton(
        key: const Key('promiseEdit'),
        onPressed: onEdit,
        child: const Text('Edit'),
      ),
    ],
  );
}

/// No promise this week: make one, or keep last week's.
class _MakePromise extends StatelessWidget {
  const _MakePromise({
    required this.previous,
    required this.kept,
    required this.onShare,
    required this.onMake,
    required this.onKeep,
  });

  final String? previous;

  /// The days last week's was kept. None says nothing: no judging copy.
  final int kept;
  final VoidCallback? onShare;
  final VoidCallback onMake;
  final ValueChanged<String> onKeep;

  @override
  Widget build(BuildContext context) {
    final last = previous;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(
          last == null ? PromiseCopy.make : 'A new week',
          style: context.steadyType.cardTitle,
        ),
        Text(
          last == null ? PromiseCopy.makeHint : 'Last week: $last',
          style: context.steadyType.body,
        ),
        if (last != null && kept > 0)
          Text(
            'You kept it on $kept ${kept == 1 ? 'day' : 'days'}.',
            key: const Key('promiseLastWeek'),
            style: context.steadyType.body,
          ),
        if (last != null)
          OutlineButton(
            key: const Key('promiseKeep'),
            onPressed: () => onKeep(last),
            alignment: Alignment.center,
            child: const Text('Keep the same promise'),
          ),
        PrimaryButton(
          key: const Key('promiseMake'),
          onPressed: onMake,
          alignment: Alignment.center,
          child: Text(last == null ? 'Make a promise' : 'Make a new one'),
        ),
        if (last != null && onShare != null)
          GhostButton(
            key: const Key('promiseShareLastWeek'),
            onPressed: onShare,
            alignment: Alignment.center,
            child: const Text('Share last week'),
          ),
      ],
    );
  }
}
