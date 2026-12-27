import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/group_waves_controller.dart';
import 'package:groups_presentation/src/group_week_controller.dart';
import 'package:groups_presentation/src/groups_week_copy.dart';
import 'package:groups_presentation/src/groups_widgets.dart';
import 'package:groups_presentation/src/my_groups_controller.dart';
import 'package:groups_presentation/src/wave_extra_view.dart';
import 'package:groups_presentation/src/your_stickers.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// "Wave at Theo" (#470, #473): a wave, with one of the set lines or one of
/// Charles's stickers if they like.
///
/// Nothing is typed. One thing at most, and tapping it again unpicks it, as
/// changing tabs does: a wave goes once a day, so it never carries something
/// that isn't on screen. Stickers they haven't unlocked are never shown,
/// counted or hinted at. The sheet closes once the wave is sent; when it
/// isn't, it says why and keeps the pick, so "Send wave" tries again.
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

enum _Tab { lines, stickers }

class _WaveSheetState extends ConsumerState<WaveSheet> {
  _Tab _tab = _Tab.lines;
  WaveExtra? _picked;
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
      child: SteadyLoading(
        loading: _sending,
        label: GroupsWeekCopy.sendingWave,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // With large text only Send wave stays put.
            if (!_large) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                child: _heading(),
              ),
              const SizedBox(height: 14),
            ],
            Flexible(
              child: SingleChildScrollView(
                // Each tab from its top, and a problem that's up there.
                key: ValueKey((_tab, _large && _failure != null)),
                padding: EdgeInsets.fromLTRB(18, _large ? 14 : 0, 18, 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_large) ...[
                      ..._problem(),
                      _heading(),
                      const SizedBox(height: 14),
                    ],
                    ...switch (_tab) {
                      _Tab.lines => [_lines()],
                      _Tab.stickers => _stickers(),
                    },
                    const SizedBox(height: 14),
                    const Text(
                      GroupsWeekCopy.oneADay,
                      style: SteadyType.body,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!_large) ..._problem(),
                  GroupsButton.primary(
                    GroupsWeekCopy.sendWave,
                    key: const Key('waveSheetSend'),
                    onPressed: _sending ? null : _send,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  void _close() => Navigator.of(context).maybePop();

  bool get _large => MediaQuery.textScalerOf(context).scale(16) > 16 * 1.5;

  /// Why it wasn't sent.
  List<Widget> _problem() => [
    if (_failure case final failure?) ...[
      GroupsProblem(
        failure,
        key: const Key('groupWaveProblem'),
        onConsentRequested: null,
      ),
      const SizedBox(height: 12),
    ],
  ];

  /// Whose wave it is, Close, and the tabs.
  Widget _heading() => Column(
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
      Text(GroupsWeekCopy.addSomething(widget.name), style: SteadyType.body),
      const SizedBox(height: 14),
      DecoratedBox(
        decoration: BoxDecoration(
          color: SteadyColors.bgScreen,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Row(
            children: [
              for (final tab in _Tab.values)
                Expanded(
                  child: _TabButton(
                    key: Key('waveTab_${tab.name}'),
                    switch (tab) {
                      _Tab.lines => GroupsWeekCopy.lines,
                      _Tab.stickers => GroupsWeekCopy.stickers,
                    },
                    selected: tab == _tab,
                    onPressed: _sending || tab == _tab
                        ? null
                        : () => setState(() {
                            _tab = tab;
                            _picked = null;
                          }),
                  ),
                ),
            ],
          ),
        ),
      ),
    ],
  );

  VoidCallback? _pick(WaveExtra extra) => _sending
      ? null
      : () => setState(() => _picked = extra == _picked ? null : extra);

  /// Two across; one across with large text.
  Widget _lines() => _Grid(
    across: _large ? 1 : 2,
    children: [
      for (final line in WaveLine.values)
        _Tile(
          key: Key('waveLine_${line.name}'),
          label: line.words,
          picked: line == _picked,
          onPressed: _pick(line),
          child: Text(
            line.words,
            textAlign: TextAlign.center,
            style: SteadyType.body.copyWith(color: SteadyColors.textPrimary),
          ),
        ),
    ],
  );

  /// The ones they've unlocked, three across, then Better together, larger:
  /// two tortoises are hard to read small.
  List<Widget> _stickers() {
    final yours = ref.watch(yourStickersProvider);
    return [
      if (yours.isNotEmpty) ...[
        const _SectionTitle(GroupsWeekCopy.yours),
        _stickerGrid(yours, across: 3),
        const SizedBox(height: 18),
      ],
      const _SectionTitle(GroupsWeekCopy.betterTogether),
      _stickerGrid(WaveSticker.betterTogether, across: 2),
    ];
  }

  Widget _stickerGrid(List<WaveSticker> stickers, {required int across}) =>
      _Grid(
        across: across,
        children: [
          for (final sticker in stickers)
            _Tile(
              key: Key('waveSticker_${sticker.name}'),
              label: '${sticker.art.label} sticker',
              picked: sticker == _picked,
              onPressed: _pick(sticker),
              child: LayoutBuilder(
                builder: (context, box) =>
                    CharlesStickerArt(sticker.art, width: box.maxWidth),
              ),
            ),
        ],
      );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: SteadyType.body.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
  );
}

/// Rows of [across], each as tall as its tallest.
class _Grid extends StatelessWidget {
  const _Grid({required this.across, required this.children});

  final int across;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 10,
    children: [
      for (var i = 0; i < children.length; i += across)
        Row(
          spacing: 10,
          children: [
            for (var j = i; j < i + across; j++)
              Expanded(
                child: j < children.length
                    ? children[j]
                    : const SizedBox.shrink(),
              ),
          ],
        ),
    ],
  );
}

class _TabButton extends StatelessWidget {
  const _TabButton(
    this.text, {
    required this.selected,
    required this.onPressed,
    super.key,
  });

  final String text;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: text,
    onTap: onPressed,
    excludeSemantics: true,
    child: Clickable(
      onPressed: onPressed,
      mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: selected ? SteadyColors.glassControlBorder : null,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Center(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: SteadyType.body.copyWith(
                fontWeight: FontWeight.w600,
                color: selected ? SteadyColors.textPrimary : null,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.label,
    required this.picked,
    required this.onPressed,
    required this.child,
    super.key,
  });

  final String label;
  final bool picked;
  final VoidCallback? onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onPressed != null,
    selected: picked,
    label: label,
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
              child: child,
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
