import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/group_waves_controller.dart';
import 'package:groups_presentation/src/group_week_controller.dart';
import 'package:groups_presentation/src/groups_week_copy.dart';
import 'package:groups_presentation/src/groups_widgets.dart';
import 'package:groups_presentation/src/my_groups_controller.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// "Wave at Theo" (#470): a wave, with one of the set lines if they like.
///
/// Nothing is typed. One line at most, and tapping it again unpicks it. The
/// sheet closes once the wave is sent; when it isn't, it says why and keeps
/// the pick, so "Send wave" tries again.
class WaveSheet extends ConsumerStatefulWidget {
  /// Creates the sheet, for the friend [memberId] called [name].
  const WaveSheet({
    required this.groupId,
    required this.memberId,
    required this.name,
    super.key,
  });

  /// The group it was opened from.
  final String groupId;

  /// Who the wave is for.
  final String memberId;

  /// Their name.
  final String name;

  @override
  ConsumerState<WaveSheet> createState() => _WaveSheetState();
}

class _WaveSheetState extends ConsumerState<WaveSheet> {
  WaveLine? _picked;
  bool _sending = false;
  Failure? _failure;

  Future<void> _send() async {
    setState(() {
      _sending = true;
      _failure = null;
    });
    final result = await ref
        .read(sentWavesProvider.notifier)
        .waveAt(widget.memberId, extra: _picked);
    if (!mounted) return;
    if (result case Err(:final failure)) {
      if (failure is GroupsMemberGoneFailure ||
          !canShowLastGroupWeek(failure)) {
        ref
          ..invalidate(myGroupsProvider)
          ..invalidate(groupWeekProvider(widget.groupId));
        unawaited(ref.read(groupWavesProvider.notifier).refreshWaves());
      }
      setState(() {
        _sending = false;
        _failure = failure;
      });
      return;
    }
    // Sent, now or already today.
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    // Closing meanwhile would hide a wave that failed.
    canPop: !_sending,
    // Opaque: it sits over the group's cards.
    child: DecoratedBox(
      key: const Key('waveSheet'),
      decoration: BoxDecoration(
        color: SteadyColors.bgCard,
        borderRadius: BorderRadius.circular(SteadyRadii.card),
        border: Border.all(color: SteadyColors.glassBorder),
        boxShadow: const [GlassTabBar.shadow],
      ),
      // Scrolls when it's taller than the screen, with large text.
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
        child: SteadyLoading(
          loading: _sending,
          label: GroupsWeekCopy.sendingWave,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        GroupsWeekCopy.waveAt(widget.name),
                        style: SteadyType.cardTitle,
                      ),
                    ),
                  ),
                  Semantics(
                    label: 'Close',
                    button: true,
                    excludeSemantics: true,
                    onTap: _sending ? null : _close,
                    child: IconButton.ghost(
                      key: const Key('waveSheetClose'),
                      icon: const Icon(LucideIcons.x),
                      onPressed: _sending ? null : _close,
                    ),
                  ),
                ],
              ),
              Text(
                GroupsWeekCopy.addALine(widget.name),
                style: SteadyType.body,
              ),
              const SizedBox(height: 16),
              _lines(context),
              const SizedBox(height: 18),
              if (_failure case final failure?) ...[
                GroupsProblem(
                  failure,
                  key: const Key('groupWaveProblem'),
                  onConsentRequested: null,
                ),
                const SizedBox(height: 12),
              ],
              GroupsButton.primary(
                GroupsWeekCopy.sendWave,
                key: const Key('waveSheetSend'),
                onPressed: _sending ? null : _send,
              ),
              const SizedBox(height: 12),
              const Text(
                GroupsWeekCopy.oneADay,
                style: SteadyType.body,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    ),
  );

  void _close() => Navigator.of(context).maybePop();

  /// Two across; one across with large text.
  Widget _lines(BuildContext context) {
    final large = MediaQuery.textScalerOf(context).scale(16) > 16 * 1.5;
    final across = large ? 1 : 2;
    final lines = [
      for (final line in WaveLine.values)
        _LineTile(
          key: Key('waveLine_${line.name}'),
          line: line,
          picked: line == _picked,
          onPressed: _sending
              ? null
              : () => setState(() => _picked = line == _picked ? null : line),
        ),
    ];
    return Column(
      spacing: 10,
      children: [
        for (var i = 0; i < lines.length; i += across)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                for (final line in lines.skip(i).take(across))
                  Expanded(child: line),
              ],
            ),
          ),
      ],
    );
  }
}

class _LineTile extends StatelessWidget {
  const _LineTile({
    required this.line,
    required this.picked,
    required this.onPressed,
    super.key,
  });

  final WaveLine line;
  final bool picked;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onPressed != null,
    selected: picked,
    label: line.words,
    onTap: onPressed,
    excludeSemantics: true,
    child: Clickable(
      onPressed: onPressed,
      mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 54),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: picked
                ? SteadyColors.accentTealTint(0.16)
                : SteadyColors.glassControlFill,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: picked
                  ? SteadyColors.accentTeal
                  : SteadyColors.glassControlBorder,
            ),
          ),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Text(
                line.words,
                textAlign: TextAlign.center,
                style: SteadyType.body.copyWith(
                  color: SteadyColors.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Shows [WaveSheet] over everything, sliding up from the bottom. Completes
/// when it's closed.
Future<void> showWaveSheet(
  BuildContext context, {
  required String groupId,
  required String memberId,
  required String name,
}) => showGeneralDialog<void>(
  context: context,
  barrierDismissible: true,
  barrierLabel: 'Close',
  barrierColor: const Color(0x99000000),
  transitionDuration: const Duration(milliseconds: 220),
  pageBuilder: (context, _, _) {
    final padding = MediaQuery.paddingOf(context);
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          12,
          padding.top + 12,
          12,
          padding.bottom + 12,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: GroupsPage.maxWidth),
          child: WaveSheet(groupId: groupId, memberId: memberId, name: name),
        ),
      ),
    );
  },
  transitionBuilder: (context, animation, _, child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
    );
    return SlideTransition(
      position: Tween(
        begin: const Offset(0, 0.25),
        end: Offset.zero,
      ).animate(curved),
      child: FadeTransition(opacity: curved, child: child),
    );
  },
);
