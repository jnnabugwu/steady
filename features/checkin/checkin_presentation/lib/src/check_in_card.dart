import 'dart:async';

import 'package:checkin_domain/checkin_domain.dart';
import 'package:checkin_presentation/src/check_in_controller.dart';
import 'package:checkin_presentation/src/check_in_format.dart';
import 'package:checkin_presentation/src/check_in_tortoise.dart';
import 'package:checkin_presentation/src/date_labels.dart';
import 'package:checkin_presentation/src/providers.dart';
import 'package:checkin_presentation/src/week_card_controller.dart';
import 'package:checkin_presentation/src/week_card_data.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// The check-in card for one calendar day (Pass 02 "Native Glass", artboard
/// A2): an eyebrow, the prompt and one [StatusOptionTile] per
/// [CheckInStatus], backed by `checkInControllerProvider(day)`.
///
/// For today the eyebrow reads "Tonight's check-in"; for another day it
/// names the day. Once the day has a status, the title confirms it was
/// "Added to this week's stack".
///
/// The tortoise ([CheckInTortoise]) stands on top of the card and dances
/// after each saved check-in.
///
/// A [GlassCard] with no outer padding, so a host screen lays it out: the
/// check-in screen (`CheckInModule`) and the app's Today screen both do.
/// Today is read from [checkInTodayProvider], so the eyebrow follows the
/// date across midnight.
///
/// Logging a status fires the CheckInLogged / CheckInPartial /
/// CheckInSkipped domain event (`CheckInController.logCheckIn`). On success
/// it re-reads the day's week (`weekCardControllerProvider`), so a
/// `CairnWeekCard` for the same week picks up the change, then calls
/// [onCheckInCompleted]. Knows nothing about routing (CLAUDE.md §5).
class CheckInCard extends ConsumerStatefulWidget {
  /// Creates the check-in card for [date].
  const CheckInCard({
    required this.date,
    this.onCheckInCompleted,
    this.onDanceWithCharles,
    super.key,
  });

  /// The day to check in for. Any time of day is accepted; it is normalized
  /// to midnight before keying [checkInControllerProvider].
  final DateTime date;

  /// Called once after a check-in is logged successfully. Not called when
  /// logging fails.
  final void Function()? onCheckInCompleted;

  /// Called when "Share a stone" is tapped, or `null` for no button. The
  /// button shows once the day has a status and looks the same whichever it
  /// is: logged, partial or skipped (#315).
  final void Function()? onDanceWithCharles;

  @override
  ConsumerState<CheckInCard> createState() => _CheckInCardState();

  static String _label(CheckInStatus status) => switch (status) {
    CheckInStatus.logged => 'Logged fully',
    CheckInStatus.partial => 'Partial',
    CheckInStatus.skipped => 'Skipped',
  };
}

class _CheckInCardState extends ConsumerState<CheckInCard> {
  /// Check-ins saved on this card; each one is a dance.
  int _dances = 0;

  @override
  Widget build(BuildContext context) {
    final date = widget.date;
    final onDanceWithCharles = widget.onDanceWithCharles;
    // Family key normalized to midnight (CLAUDE.md §4): one provider per
    // calendar day.
    final day = DateTime(date.year, date.month, date.day);
    final provider = checkInControllerProvider(day);
    final checkIn = ref.watch(provider);
    final isToday = day == ref.watch(checkInTodayProvider);

    Future<void> log(CheckInStatus status) async {
      await ref.read(provider.notifier).logCheckIn(status);
      if (!context.mounted) return;
      if (ref.read(provider) is AsyncData<CheckInStatus?>) {
        // The week now holds a new status: re-read it so the cairn's other
        // data and the share card both see the store as it is now.
        ref.invalidate(weekCardControllerProvider(weekCardStart(day)));
        setState(() => _dances++);
        widget.onCheckInCompleted?.call();
      }
    }

    // The last saved status: loading and error states carry it over (see
    // `CheckInController.logCheckIn`), so a write in flight or a failed
    // change keeps the saved tile selected, matching the cairn.
    final current = checkIn.value;
    final eyebrow = isToday
        ? "Tonight's check-in"
        : 'Check-in · ${dayAndDate(day)}';
    // The artboard's title becomes "Added to this week's stack" once the
    // day has a status.
    final title = current != null
        ? 'Added to this week’s stack'
        : isToday
        ? 'How did tracking go today?'
        : 'How did tracking go on ${fullWeekday(day)}?';

    // The first read: nothing known yet, not even a failure. Anything
    // loading after that (with a saved status, or after a failed read) is
    // a save.
    final firstRead =
        checkIn.isLoading && !checkIn.hasValue && !checkIn.hasError;

    final card = GlassCard(
      // The first read shows a skeleton of the card, since the title and
      // the selected tile are still coming. A save has nothing new to show,
      // so it gets the bar on the card, with the tiles disabled
      // (docs/ux_practices.md, "Loading").
      child: SteadyLoading(
        loading: checkIn.isLoading,
        label: firstRead ? 'Loading your check-in' : 'Saving your check-in',
        barOffset: SteadyLoading.barOffsetInPadding(18),
        skeleton: _CheckInCardSkeleton(eyebrow: eyebrow, title: title),
        child: firstRead
            ? null
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 14,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      Text(eyebrow.toUpperCase(), style: SteadyType.eyebrow),
                      Text(
                        title,
                        key: const Key('checkInTitle'),
                        style: SteadyType.cardTitle,
                      ),
                    ],
                  ),
                  // One error state covers both the initial read and a failed
                  // write, so the message doesn't name the operation.
                  if (checkIn case AsyncError(:final error))
                    Text(
                      error is Failure
                          ? 'Something went wrong: ${error.message}'
                          : 'Something went wrong',
                      style: SteadyType.body,
                    ),
                  Row(
                    spacing: 8,
                    children: [
                      for (final status in CheckInStatus.values)
                        Expanded(
                          child: StatusOptionTile(
                            key: Key('checkInButton_${status.name}'),
                            status: loggingStatusFor(status),
                            label: CheckInCard._label(status),
                            selected: current == status,
                            // Disabled while the initial read or a write is in
                            // flight; the controller also ignores writes then.
                            onPressed: checkIn.isLoading
                                ? null
                                : () => unawaited(log(status)),
                          ),
                        ),
                    ],
                  ),
                  if (current != null && onDanceWithCharles != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Semantics(
                        button: true,
                        label: 'Dance with Charles',
                        child: GestureDetector(
                          key: const Key('checkInDance'),
                          behavior: HitTestBehavior.opaque,
                          onTap: onDanceWithCharles,
                          child: const SizedBox(
                            height: 44,
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Dance with Charles',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  color: SteadyColors.accentTealHover,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Painted before the card, moved down so its feet meet the edge.
        Transform.translate(
          offset: const Offset(0, CheckInTortoise.feetInset),
          child: Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 24),
              child: CheckInTortoise(dances: _dances),
            ),
          ),
        ),
        card,
      ],
    );
  }
}

/// The card while its first read runs: the eyebrow, the title as a line
/// and a block per tile, at the card's own sizes so nothing moves when the
/// check-in arrives.
class _CheckInCardSkeleton extends StatelessWidget {
  const _CheckInCardSkeleton({required this.eyebrow, required this.title});

  final String eyebrow;

  /// The title before a status is known; laid out invisibly, so the line
  /// stands where the real title will be, at its height.
  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('checkInCardSkeleton'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Text(eyebrow.toUpperCase(), style: SteadyType.eyebrow),
            Stack(
              children: [
                Opacity(
                  opacity: 0,
                  child: Text(title, style: SteadyType.cardTitle),
                ),
                const Positioned.fill(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: SteadySkeleton.line(widthFactor: 0.7),
                  ),
                ),
              ],
            ),
          ],
        ),
        Row(
          spacing: 8,
          children: [
            for (final _ in CheckInStatus.values)
              const Expanded(
                child: SteadySkeleton.box(
                  height: StatusOptionTile.height,
                  radius: SteadyRadii.option,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
