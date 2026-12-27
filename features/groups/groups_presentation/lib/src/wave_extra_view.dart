import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/groups_week_copy.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// The drawing of a sticker, the one with the same name.
extension WaveStickerArt on WaveSticker {
  /// What it looks like, and what it's called.
  CharlesSticker get art => CharlesSticker.values.byName(name);
}

/// What came with a wave, or went with one: the line in quotes, or the
/// sticker, which screen readers call by its name.
class WaveExtraView extends StatelessWidget {
  /// Shows [extra].
  const WaveExtraView(this.extra, {this.align = TextAlign.start, super.key});

  /// The line or sticker.
  final WaveExtra extra;

  /// Which side it's on.
  final TextAlign align;

  @override
  Widget build(BuildContext context) => switch (extra) {
    final WaveLine line => Text(
      GroupsWeekCopy.quoted(line),
      textAlign: align,
      style: context.steadyType.body.copyWith(
        color: context.steadyColors.textPrimary,
      ),
    ),
    final WaveSticker sticker => Align(
      alignment: align == TextAlign.center
          ? Alignment.center
          : AlignmentDirectional.centerStart,
      heightFactor: 1,
      child: CharlesStickerArt(sticker.art),
    ),
  };
}
