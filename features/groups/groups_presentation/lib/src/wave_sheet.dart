import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/group_waves_controller.dart';
import 'package:groups_presentation/src/group_week_controller.dart';
import 'package:groups_presentation/src/groups_week_copy.dart';
import 'package:groups_presentation/src/groups_widgets.dart';
import 'package:groups_presentation/src/my_groups_controller.dart';
import 'package:groups_presentation/src/person_cairn.dart';
import 'package:groups_presentation/src/providers.dart';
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
    required this.ownId,
    super.key,
  });

  /// The person's own member ID, so the friend's stack has the tint it has in
  /// the group.
  final String? ownId;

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
  // On the new sticker, for someone who just chose to send it (#474).
  late WaveExtra? _picked = ref.read(stickerToSendProvider);
  late _Tab _tab = _picked == null ? _Tab.lines : _Tab.stickers;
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
    ref.read(stickerToSendProvider.notifier).endStickerChoice();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final stack = SteadySheetScene.fits(context) ? _stack() : null;
    return PopScope(
      // Closing meanwhile would hide a wave that failed.
      canPop: !_sending,
      child: SteadySheet(
        key: const Key('waveSheet'),
        child: SteadyLoading(
          loading: _sending,
          label: GroupsWeekCopy.sendingWave,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (stack != null)
                SteadySheetScene(cairn: stack, close: _closeButton()),
              // With large text only Send wave stays put.
              if (!_large) ...[
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    stack == null ? 14 : 8,
                    20,
                    0,
                  ),
                  child: _heading(close: stack == null),
                ),
                const SizedBox(height: 14),
              ],
              Flexible(
                child: SingleChildScrollView(
                  // Each tab from its top, and a problem that's up there.
                  key: ValueKey((_tab, _large && _failure != null)),
                  padding: EdgeInsets.fromLTRB(20, _large ? 14 : 0, 20, 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_large) ...[
                        ..._problem(),
                        _heading(close: true),
                        const SizedBox(height: 14),
                      ],
                      ...switch (_tab) {
                        _Tab.lines => [_lines()],
                        _Tab.stickers => _stickers(),
                      },
                      const SizedBox(height: 14),
                      Text(
                        GroupsWeekCopy.oneADay,
                        style: context.steadyType.body,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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
  }

  /// The friend's own, as the group last showed it.
  Widget? _stack() {
    final week = ref.watch(lastGroupWeeksProvider)[widget.groupId]?.week;
    final person = week?.people
        .where((p) => p.memberId == widget.memberId)
        .firstOrNull;
    if (week == null || person == null) return null;
    return PersonCairn(
      key: const Key('waveSheetStack'),
      week: week,
      person: person,
      memberId: widget.ownId,
      today: ref.watch(groupsTodayProvider),
      scale: const Size(.76, .74),
    );
  }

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

  Widget _closeButton() => Semantics(
    label: 'Close',
    button: true,
    excludeSemantics: true,
    onTap: _sending ? null : _close,
    child: IconButton.ghost(
      key: const Key('waveSheetClose'),
      icon: const Icon(LucideIcons.x),
      onPressed: _sending ? null : _close,
    ),
  );

  /// Whose wave it is, the tabs, and Close when the scene doesn't have it.
  Widget _heading({required bool close}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                GroupsWeekCopy.waveAt(widget.name),
                style: context.steadyType.headline.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          if (close) _closeButton(),
        ],
      ),
      Text(
        GroupsWeekCopy.addSomething(widget.name),
        style: context.steadyType.body,
      ),
      const SizedBox(height: 14),
      DecoratedBox(
        decoration: BoxDecoration(
          color: context.steadyColors.glassControlFill,
          borderRadius: BorderRadius.circular(SteadyRadii.pill),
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
            style: context.steadyType.body.copyWith(
              color: context.steadyColors.textPrimary,
            ),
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
        style: context.steadyType.body.copyWith(fontWeight: FontWeight.w600),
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
            color: selected ? context.steadyColors.glassControlBorder : null,
            borderRadius: BorderRadius.circular(SteadyRadii.pill),
          ),
          child: Center(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: context.steadyType.body.copyWith(
                fontWeight: FontWeight.w600,
                color: selected ? context.steadyColors.textPrimary : null,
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
                ? context.steadyColors.accentTealTint(0.16)
                : context.steadyColors.glassControlFill,
            borderRadius: BorderRadius.circular(SteadyRadii.option),
            border: Border.all(
              color: picked
                  ? context.steadyColors.accentTeal
                  : context.steadyColors.glassControlBorder,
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
  required String? ownId,
}) => showGroupsSheet<void>(
  context,
  WaveSheet(groupId: groupId, memberId: memberId, name: name, ownId: ownId),
);
