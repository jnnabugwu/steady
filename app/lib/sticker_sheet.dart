/// The sticker picker (#314): choose a sticker and its colour, then copy it
/// (to paste on top of a photo in Instagram Stories) or share it.
///
/// Like the Story card, what's on a sticker is the person's choice each
/// time, and nothing is stored or sent by Steady: the PNG is rendered,
/// copied or handed to the share sheet and dropped. A sticker with nothing
/// to show is left out of the list.
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:analytics/analytics.dart';
import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:failures/failures.dart';
import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/sticker_art.dart';
import 'package:steady/sticker_pasteboard.dart';
import 'package:steady/stickers.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:workouts_domain/workouts_domain.dart';
import 'package:workouts_presentation/workouts_presentation.dart';

/// Opens the sticker picker for the week containing [day] (local midnight),
/// as its own dialog. [first] is the sticker to start on, when it has
/// something to show (a finished workout's button opens
/// [StickerKind.oneWorkout]).
Future<void> showStickerSheet(
  BuildContext context, {
  required DateTime day,
  StickerKind first = StickerKind.justHim,
}) => showOverlay<void>(
  context,
  const DialogConfiguration(),
  builder: (_) =>
      StickerSheet(day: DateTime(day.year, day.month, day.day), first: first),
).future;

/// The sticker picker as its own dialog: a title and [StickerPicker].
class StickerSheet extends StatelessWidget {
  /// Creates the dialog for the week containing [day].
  const StickerSheet({
    required this.day,
    this.first = StickerKind.justHim,
    super.key,
  });

  /// Today, at local midnight.
  final DateTime day;

  /// The sticker to start on.
  final StickerKind first;

  static const _dialogWidth = 320.0;

  @override
  Widget build(BuildContext context) {
    return ModalBackdrop(
      theme: ModalBackdropTheme(
        borderRadius: BorderRadius.circular(SteadyRadii.card),
        barrierColor: context.steadyColors.scrim,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.steadyColors.bgCard,
          borderRadius: BorderRadius.circular(SteadyRadii.card),
        ),
        child: GlassCard(
          child: SizedBox(
            width: _dialogWidth,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(
                        'Sticker'.toUpperCase(),
                        style: context.steadyType.eyebrow,
                      ),
                      Text(
                        'Put Steady on your photo',
                        style: context.steadyType.cardTitle,
                      ),
                    ],
                  ),
                  StickerPicker(
                    day: day,
                    first: first,
                    onClose: () => unawaited(closeOverlay<void>(context)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Choose a sticker and its colour, then copy it or share it. Tap the
/// preview to copy and hold it to share, as the buttons do. Used by
/// [StickerSheet] and by Share your week's Stickers tab.
class StickerPicker extends ConsumerStatefulWidget {
  /// Creates the picker for the week containing [day].
  const StickerPicker({
    required this.day,
    this.first = StickerKind.justHim,
    this.onClose,
    super.key,
  });

  /// Today, at local midnight.
  final DateTime day;

  /// The sticker to start on.
  final StickerKind first;

  /// Called by the Close button, which is left out when `null`.
  final VoidCallback? onClose;

  @override
  ConsumerState<StickerPicker> createState() => _StickerPickerState();
}

class _StickerPickerState extends ConsumerState<StickerPicker> {
  final GlobalKey _artKey = GlobalKey();
  final GlobalKey _shareKey = GlobalKey();
  final TextEditingController _line = TextEditingController();

  // Pure local UI state (CLAUDE.md §4).
  late StickerKind _kind = widget.first;
  StickerInk _ink = StickerInk.white;
  bool _busy = false;
  String? _message;
  Failure? _failure;

  @override
  void dispose() {
    _line.dispose();
    super.dispose();
  }

  StickerWeek? _week() {
    final day = widget.day;
    final week = ref.watch(weekCardControllerProvider(weekCardStart(day)));
    final data = week.value;
    if (data == null) return null;
    final window = healthHistoryWindow(day);
    final health =
        ref.watch(healthDayTotalsProvider(window.start, window.end)).value ??
        const <DateTime, HealthDayTotals>{};
    final workouts = ref.watch(workoutsSupportAvailableProvider)
        ? ref.watch(workoutWeekStateProvider(day)).value
        : null;
    return buildStickerWeek(
      start: data.weekStart,
      days: [
        for (final d in data.days)
          (date: d.date, status: d.status, steps: d.steps),
      ],
      liveSteps: {
        for (final MapEntry(key: d, value: t) in health.entries) d: ?t.steps,
      },
      workouts: workouts == null
          ? 0
          : workouts.week.items.fold<int>(0, (n, i) => n + i.count),
      plan: workouts == null ? const [] : _planRows(workouts, data),
      latestWorkout: _latest(workouts),
    );
  }

  List<StickerPlanRow> _planRows(WorkoutWeekState state, WeekCardData data) => [
    for (final item in state.week.items)
      StickerPlanRow(
        name: item.item.name,
        done: [for (final d in data.days) state.doneOn(item, d.date)],
      ),
  ];

  StickerWorkout? _latest(WorkoutWeekState? state) {
    if (state == null || state.workouts.isEmpty) return null;
    final w = state.workouts.last;
    return StickerWorkout(
      name: workoutTypeName(w.activityType),
      seconds: w.durationSeconds,
    );
  }

  @override
  Widget build(BuildContext context) {
    final week = _week();
    final available = week == null
        ? const <StickerKind>[]
        : availableStickers(week, line: _line.text);
    // "He says it" stays picked while its line is empty, so the field shows.
    final kind = available.contains(_kind) || _kind == StickerKind.heSays
        ? _kind
        : (available.isEmpty ? null : available.first);
    final drawn = kind != null && available.contains(kind);
    final ready = week != null && drawn && !_busy;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        GestureDetector(
          // Tap copies, hold shares (#315): the buttons do the same.
          key: const Key('stickerTapTarget'),
          behavior: HitTestBehavior.opaque,
          onTap: ready && ref.read(stickerPasteboardProvider) != null
              ? () => unawaited(_copy(kind))
              : null,
          onLongPress: ready ? () => unawaited(_share(kind)) : null,
          child: Semantics(
            label: 'Sticker preview. Tap to copy, hold to share.',
            child: SteadyAlwaysDark(
              child: Container(
                key: const Key('stickerPreview'),
                height: 200,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFF2A302F),
                  borderRadius: BorderRadius.circular(SteadyRadii.tile),
                ),
                child: week == null || kind == null || !drawn
                    ? Text(
                        kind == StickerKind.heSays ? 'Type what he says' : '',
                        style: const SteadyTextStyles(SteadyPalette.dark).body,
                      )
                    : FittedBox(
                        child: RepaintBoundary(
                          key: _artKey,
                          child: StickerArt(
                            key: const Key('stickerArt'),
                            kind: kind,
                            week: week,
                            ink: _ink,
                            line: _line.text,
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final k in StickerKind.values)
              if (k == StickerKind.heSays || available.contains(k))
                _chip(k, selected: k == kind),
          ],
        ),
        if (kind == StickerKind.heSays)
          TextField(
            key: const Key('stickerLine'),
            controller: _line,
            placeholder: const Text('A short line (28 characters)'),
            inputFormatters: [
              LengthLimitingTextInputFormatter(stickerLineMaxChars),
            ],
            onChanged: (_) => setState(() {}),
          ),
        Row(
          spacing: 8,
          children: [
            for (final ink in StickerInk.values)
              GestureDetector(
                key: Key('stickerInk_${ink.name}'),
                onTap: () => setState(() => _ink = ink),
                child: Semantics(
                  label: 'Text colour ${ink.name}',
                  selected: ink == _ink,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: ink.color,
                      border: Border.all(
                        color: ink == _ink
                            ? context.steadyColors.textPrimary
                            : context.steadyColors.overlayTint(0.2),
                        width: ink == _ink ? 3 : 1,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (_message case final message?)
          Text(message, style: context.steadyType.body),
        if (_failure case final failure?)
          Text(
            "Couldn't do that: ${failure.message}",
            style: context.steadyType.body,
          ),
        Row(
          spacing: 8,
          children: [
            if (widget.onClose case final onClose?)
              OutlineButton(
                key: const Key('stickerCloseButton'),
                onPressed: onClose,
                child: const Text('Close'),
              ),
            if (ref.watch(stickerPasteboardProvider) != null)
              Expanded(
                child: PrimaryButton(
                  key: const Key('stickerCopyButton'),
                  onPressed: ready ? () => unawaited(_copy(kind)) : null,
                  alignment: Alignment.center,
                  child: const Text('Copy'),
                ),
              ),
            Expanded(
              child: KeyedSubtree(
                key: _shareKey,
                child: OutlineButton(
                  key: const Key('stickerShareButton'),
                  onPressed: ready ? () => unawaited(_share(kind)) : null,
                  child: const Center(child: Text('Share')),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _chip(StickerKind kind, {required bool selected}) => GestureDetector(
    key: Key('sticker_${kind.label}'),
    onTap: () => setState(() {
      _kind = kind;
      _message = null;
      _failure = null;
    }),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(SteadyRadii.tile),
        color: selected ? context.steadyColors.accentTealTint(0.25) : null,
        border: Border.all(
          color: selected
              ? context.steadyColors.accentTeal
              : context.steadyColors.overlayTint(0.2),
        ),
      ),
      child: Text(kind.title, style: context.steadyType.body),
    ),
  );

  Future<Uint8List?> _render() async {
    final rendered = await renderWeekCardPng(
      _artKey,
      // ignore: avoid_redundant_argument_values, a sticker's own sharpness.
      pixelRatio: stickerPixelRatio,
    );
    switch (rendered) {
      case Ok(:final value):
        return value;
      case Err(:final failure):
        if (mounted) setState(() => _failure = failure);
        return null;
    }
  }

  Future<void> _copy(StickerKind kind) async {
    final pasteboard = ref.read(stickerPasteboardProvider);
    if (pasteboard == null) return;
    final analytics = ref.read(analyticsProvider);
    setState(() {
      _busy = true;
      _message = null;
      _failure = null;
    });
    final png = await _render();
    if (!mounted) return;
    if (png == null) {
      setState(() => _busy = false);
      return;
    }
    final result = await pasteboard.copyPng(png);
    if (!mounted) return;
    switch (result) {
      case Ok():
        analytics.record(
          AnalyticsEvent.stickerCopied(sticker: kind.label, way: 'copy'),
        );
        setState(() {
          _busy = false;
          _message = 'Copied, paste it on your story';
        });
      case Err(:final failure):
        setState(() {
          _busy = false;
          _failure = failure;
        });
    }
  }

  Future<void> _share(StickerKind kind) async {
    final origin = _globalRect(_shareKey);
    final analytics = ref.read(analyticsProvider);
    final sharer = ref.read(weekCardSharerProvider);
    setState(() {
      _busy = true;
      _message = null;
      _failure = null;
    });
    final png = await _render();
    if (!mounted) return;
    if (png == null) {
      setState(() => _busy = false);
      return;
    }
    final result = await sharer(
      png: png,
      fileName: 'steady-sticker-${kind.label}.png',
      origin: origin,
    );
    if (!mounted) return;
    switch (result) {
      case Ok(:final value):
        if (value.status == ShareStatus.shared) {
          analytics.record(
            AnalyticsEvent.stickerCopied(sticker: kind.label, way: 'share'),
          );
        }
        setState(() => _busy = false);
      case Err(:final failure):
        setState(() {
          _busy = false;
          _failure = failure;
        });
    }
  }

  static Rect? _globalRect(GlobalKey key) {
    final box = key.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }
}
