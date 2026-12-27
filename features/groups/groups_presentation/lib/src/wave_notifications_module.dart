import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:groups_presentation/src/groups_copy.dart';
import 'package:groups_presentation/src/groups_widgets.dart';
import 'package:groups_presentation/src/wave_notifications_controller.dart';
import 'package:groups_presentation/src/wave_notifications_copy.dart';
import 'package:groups_presentation/src/wave_notifications_sync.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Why Steady would notify about waves, before iOS asks (#414, mockup 14).
/// The app shows it once, after they start or join a group, when
/// [WaveNotificationsSync.shouldAskAboutWaves] says so.
///
/// Showing it is what counts as asked: "Not now", going back or closing
/// Steady all mean it doesn't come up again. Settings → Groups can still
/// allow them.
///
/// Knows nothing about routing (CLAUDE.md §5).
class WaveNotificationsModule extends ConsumerStatefulWidget {
  /// Creates the screen.
  const WaveNotificationsModule({required this.onDone, super.key});

  /// They answered, whatever they said.
  final VoidCallback onDone;

  @override
  ConsumerState<WaveNotificationsModule> createState() =>
      _WaveNotificationsModuleState();
}

class _WaveNotificationsModuleState
    extends ConsumerState<WaveNotificationsModule> {
  bool _asking = false;

  @override
  void initState() {
    super.initState();
    unawaited(ref.read(waveNotificationsProvider)?.markAsked());
  }

  Future<void> _continue() async {
    setState(() => _asking = true);
    // The token goes after this screen: sending it isn't worth a wait.
    await ref.read(waveNotificationsProvider)?.requestPermission();
    if (!mounted) return;
    unawaited(
      ref.read(waveNotificationsSyncProvider.notifier).syncWaveNotifications(),
    );
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) => GroupsPage(
    title: GroupsCopy.title,
    onBack: widget.onDone,
    busy: _asking,
    child: GroupsMessage(
      key: const Key('waveNotificationsAsk'),
      title: WaveNotificationsCopy.askTitle,
      text: WaveNotificationsCopy.ask,
      children: [
        GroupsButton.primary(
          WaveNotificationsCopy.proceed,
          key: const Key('waveNotificationsContinue'),
          onPressed: _asking ? null : () => unawaited(_continue()),
        ),
        const SizedBox(height: 10),
        GroupsButton.secondary(
          WaveNotificationsCopy.notNow,
          key: const Key('waveNotificationsNotNow'),
          onPressed: _asking ? null : widget.onDone,
        ),
      ],
    ),
  );
}

/// "Wave notifications" in Settings → Groups (#414, mockup 16), one of
/// `GroupsSettingsCard`'s `children`: the switch, and what to do when iOS has
/// notifications off.
///
/// Renders nothing for someone who isn't in Groups. Reads iOS's answer again
/// on every return to Steady, since it's changed in iOS Settings.
class WaveNotificationsSettings extends ConsumerStatefulWidget {
  /// Creates it.
  const WaveNotificationsSettings({super.key});

  @override
  ConsumerState<WaveNotificationsSettings> createState() =>
      _WaveNotificationsSettingsState();
}

class _WaveNotificationsSettingsState
    extends ConsumerState<WaveNotificationsSettings> {
  late final AppLifecycleListener _lifecycle;

  // Pure UI state (CLAUDE.md §4).
  bool _busy = false;
  bool _settingsFailed = false;

  WaveNotificationsController get _controller =>
      ref.read(waveNotificationsControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.invalidate(waveNotificationsControllerProvider),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _change(Future<void> Function() change) async {
    if (_busy) return;
    setState(() => _busy = true);
    await change();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _openSettings() async {
    setState(() => _settingsFailed = false);
    final opened = await _controller.openNotificationSettings();
    if (mounted && !opened) setState(() => _settingsFailed = true);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(waveNotificationsControllerProvider);
    final view = state.value;
    if (view == null) return const SizedBox.shrink();
    return Padding(
      key: const Key('waveNotificationsSettings'),
      // Its own gap: there's none for someone who isn't in Groups.
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              WaveNotificationsCopy.title,
              style: context.steadyType.cardTitle,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            WaveNotificationsCopy.description,
            style: context.steadyType.body,
          ),
          const SizedBox(height: 12),
          _switch(view.on),
          ...switch (view.block) {
            null => const [],
            WaveNotificationsBlock.notAsked => _blocked(
              WaveNotificationsCopy.notAllowedYet,
              key: 'waveNotificationsAllow',
              label: WaveNotificationsCopy.allow,
              onPressed: () =>
                  unawaited(_change(_controller.allowWaveNotifications)),
            ),
            WaveNotificationsBlock.offInSettings => _blocked(
              WaveNotificationsCopy.offInSettings,
              key: 'waveNotificationsOpenSettings',
              label: WaveNotificationsCopy.openSettings,
              onPressed: () => unawaited(_openSettings()),
            ),
          },
          if (_settingsFailed && view.block != null)
            _line(WaveNotificationsCopy.settingsFailed),
          if (view.stillTurningOff && !_busy)
            _line(WaveNotificationsCopy.stillTurningOff),
          if (state.hasError) _line(WaveNotificationsCopy.problem),
        ],
      ),
    );
  }

  void _toggle(bool on) => unawaited(
    _change(
      on
          ? _controller.turnOnWaveNotifications
          : _controller.turnOffWaveNotifications,
    ),
  );

  Widget _switch(bool on) {
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Text(
                WaveNotificationsCopy.switchLabel,
                style: context.steadyType.body,
              ),
            ),
            Switch(
              key: const Key('waveNotificationsSwitch'),
              value: on,
              onChanged: _busy ? null : _toggle,
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _blocked(
    String text, {
    required String key,
    required String label,
    required VoidCallback onPressed,
  }) => [
    _line(text),
    const SizedBox(height: 12),
    ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: OutlineButton(
        key: Key(key),
        onPressed: _busy ? null : onPressed,
        child: Text(label),
      ),
    ),
  ];

  Widget _line(String text) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Semantics(
      liveRegion: true,
      child: Text(text, style: context.steadyType.body),
    ),
  );
}
