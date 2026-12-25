import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:groups_presentation/src/group_waves_controller.dart';
import 'package:groups_presentation/src/groups_week_copy.dart';
import 'package:groups_presentation/src/providers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Whether Today has a wave to say, so it can leave the line's spacing out
/// too.
bool groupWaveLineShows(WidgetRef ref) =>
    ref.watch(groupsSupportAvailableProvider) &&
    _lineFor(ref.watch(groupWavesProvider)) != null;

/// Friends who waved and the group to open: of the waves not opened yet, the
/// first one's group and everyone in it who waved. Friends from another
/// group get the line next.
({String groupId, List<String> names})? _lineFor(List<ReceivedWave> waves) {
  final fresh = [
    for (final received in waves)
      if (!received.opened) received.wave,
  ];
  for (final wave in fresh) {
    for (final groupId in wave.groupIds) {
      return (
        groupId: groupId,
        names: [
          for (final other in fresh)
            if (other.groupIds.contains(groupId)) other.name,
        ],
      );
    }
  }
  return null;
}

/// Today's one line about Groups (#411): "Maya waved at you". It opens that
/// group, and goes once the group was opened or at midnight. Nothing when
/// nobody has waved, and where Groups aren't bound.
class GroupWaveLine extends ConsumerWidget {
  /// Creates the line.
  const GroupWaveLine({required this.onOpen, super.key});

  /// Opens the group with that ID.
  final void Function(String groupId) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(groupsSupportAvailableProvider)) {
      return const SizedBox.shrink();
    }
    final line = _lineFor(ref.watch(groupWavesProvider));
    if (line == null) return const SizedBox.shrink();
    final text = GroupsWeekCopy.waveLine(line.names);
    return Semantics(
      button: true,
      label: text,
      onTap: () => onOpen(line.groupId),
      excludeSemantics: true,
      child: Clickable(
        key: const Key('groupWaveLine'),
        onPressed: () => onOpen(line.groupId),
        child: GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Row(
            spacing: 12,
            children: [
              const Icon(
                LucideIcons.hand,
                size: 20,
                color: SteadyColors.accentTealHover,
              ),
              Expanded(
                child: Text(
                  text,
                  style: SteadyType.body.copyWith(
                    color: SteadyColors.textPrimary,
                  ),
                ),
              ),
              const Icon(
                LucideIcons.chevronRight,
                size: 20,
                color: SteadyColors.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
