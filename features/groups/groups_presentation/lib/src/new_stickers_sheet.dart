import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/groups_week_copy.dart';
import 'package:groups_presentation/src/groups_widgets.dart';
import 'package:groups_presentation/src/wave_extra_view.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// "You have a new sticker" (#474), one sheet however many arrived.
///
/// Calm: no confetti, no count and nothing about the next one. "Choose a
/// friend" when there's someone they haven't waved at today; only "Done"
/// when there isn't. Pops with whether they want to choose.
class NewStickersSheet extends StatelessWidget {
  /// Creates the sheet for [stickers].
  const NewStickersSheet({
    required this.stickers,
    required this.canSend,
    required this.weekEndsToday,
    required this.moreToCome,
    super.key,
  });

  /// What arrived, in the order it came.
  final List<WaveSticker> stickers;

  /// Whether there's a friend they haven't waved at today.
  final bool canSend;

  /// Whether today is a Thursday: a full week is "this week" only then.
  final bool weekEndsToday;

  /// Whether another seven stones will bring one.
  final bool moreToCome;

  @override
  Widget build(BuildContext context) {
    final large = MediaQuery.textScalerOf(context).scale(16) > 16 * 1.5;
    return DecoratedBox(
      key: const Key('newStickersSheet'),
      decoration: BoxDecoration(
        color: context.steadyColors.bgCard,
        borderRadius: BorderRadius.circular(SteadyRadii.card),
        border: Border.all(color: context.steadyColors.glassBorder),
        boxShadow: [FloatingSurface.shadow(context)],
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 24, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final sticker in newestFirst(stickers))
                  CharlesStickerArt(
                    sticker.art,
                    width: stickers.length == 1 ? 180 : 130,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Semantics(
              header: true,
              child: Text(
                GroupsWeekCopy.newStickers(stickers.length),
                style: context.steadyType.cardTitle,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              GroupsWeekCopy.yoursToKeep(
                stickers,
                weekEndsToday: weekEndsToday,
                canSend: canSend,
              ),
              style: context.steadyType.body,
              textAlign: TextAlign.center,
            ),
            SizedBox(height: large ? 12 : 20),
            if (canSend) ...[
              GroupsButton.primary(
                GroupsWeekCopy.chooseAFriend,
                key: const Key('newStickersChoose'),
                onPressed: () => Navigator.of(context).pop(true),
              ),
              const SizedBox(height: 10),
              GroupsButton.secondary(
                GroupsWeekCopy.notNow,
                key: const Key('newStickersNotNow'),
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ] else
              GroupsButton.primary(
                GroupsWeekCopy.done,
                key: const Key('newStickersDone'),
                onPressed: () => Navigator.of(context).pop(false),
              ),
            if (moreToCome) ...[
              const SizedBox(height: 14),
              Text(
                GroupsWeekCopy.everySevenStones,
                style: context.steadyType.body,
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// As they're shown, and the first is the one "Choose a friend" picks.
  static List<WaveSticker> newestFirst(List<WaveSticker> stickers) =>
      stickers.reversed.toList();
}

/// Shows [NewStickersSheet] over everything. Whether they want to choose a
/// friend; closing it another way is a no.
Future<bool> showNewStickersSheet(
  BuildContext context, {
  required List<WaveSticker> stickers,
  required bool canSend,
  required bool weekEndsToday,
  required bool moreToCome,
}) async =>
    await showGroupsSheet<bool>(
      context,
      NewStickersSheet(
        stickers: stickers,
        canSend: canSend,
        weekEndsToday: weekEndsToday,
        moreToCome: moreToCome,
      ),
    ) ??
    false;
