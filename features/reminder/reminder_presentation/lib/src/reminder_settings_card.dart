import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reminder_domain/reminder_domain.dart';
import 'package:reminder_presentation/src/providers.dart';
import 'package:reminder_presentation/src/reminder_settings_controller.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// Settings' "Check-in reminder" card (#211), iPhone only: what the
/// reminder is, its switch, its time, and the way back to iOS Settings
/// when notifications are off there.
///
/// Renders nothing unless [reminderSupportAvailableProvider] is `true`.
/// Re-reads the permission on every return to the app, since it's changed
/// in iOS Settings.
class CheckInReminderSettingsCard extends ConsumerStatefulWidget {
  /// Creates the card.
  const CheckInReminderSettingsCard({super.key});

  @override
  ConsumerState<CheckInReminderSettingsCard> createState() =>
      _CheckInReminderSettingsCardState();
}

class _CheckInReminderSettingsCardState
    extends ConsumerState<CheckInReminderSettingsCard> {
  late final AppLifecycleListener _lifecycle;

  // Pure UI state (CLAUDE.md §4): iOS Settings didn't open.
  bool _settingsFailed = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (ref.read(reminderSupportAvailableProvider)) {
          ref.invalidate(reminderSettingsControllerProvider);
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _openSettings() async {
    setState(() => _settingsFailed = false);
    final opened = await ref
        .read(reminderSettingsControllerProvider.notifier)
        .openNotificationSettings();
    if (mounted && !opened) setState(() => _settingsFailed = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(reminderSupportAvailableProvider)) {
      return const SizedBox.shrink();
    }
    final reminder = ref.watch(reminderSettingsControllerProvider);
    final controller = ref.read(reminderSettingsControllerProvider.notifier);
    final view = reminder.value;
    final settings = view?.settings ?? ReminderSettings.initial;

    return SteadyCard(
      key: const Key('checkInReminderCard'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MergeSemantics(
            child: SteadySectionTitle(
              'Check-in reminder',
              trailing: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Switch(
                  key: const Key('checkInReminderSwitch'),
                  value: settings.enabled,
                  onChanged: reminder.isLoading || view == null
                      ? null
                      : (on) => unawaited(
                          on
                              ? controller.turnOnCheckInReminder(
                                  from: ReminderAnsweredFrom.settings,
                                )
                              : controller.turnOffCheckInReminder(
                                  from: ReminderAnsweredFrom.settings,
                                ),
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'An evening notification if you haven’t checked in. Press and '
            'hold it to answer.',
            key: const Key('checkInReminderDescription'),
            style: context.steadyType.body,
          ),

          if (settings.enabled) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: Text('Time', style: context.steadyType.body)),
                TimePicker(
                  key: const Key('checkInReminderTime'),
                  value: TimeOfDay(
                    hour: settings.hour,
                    minute: settings.minute,
                  ),
                  // The default, a centered dialog, and never a popover: a
                  // popover opens below the row and runs under the floating
                  // tab bar, worst in 12-hour time, where it's taller. The
                  // dialog also saves once, on Save, not on every tick.
                  dialogTitle: const Text('Reminder time'),
                  enabled: !reminder.isLoading,
                  onChanged: (time) {
                    if (time == null) return;
                    unawaited(
                      controller.changeCheckInReminderTime(
                        hour: time.hour,
                        minute: time.minute,
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
          if (view?.permission == ReminderPermission.denied) ...[
            const SizedBox(height: 12),
            Text(
              'Notifications for Steady are off in iOS Settings, so the '
              "reminder can't arrive.",
              key: const Key('checkInReminderDenied'),
              style: context.steadyType.body,
            ),
            const SizedBox(height: 8),
            SteadyLink(
              'Open Settings',
              key: const Key('checkInReminderOpenSettings'),
              onPressed: () => unawaited(_openSettings()),
              chevron: true,
            ),
            if (_settingsFailed) ...[
              const SizedBox(height: 8),
              Text(
                "Couldn't open Settings. Open the Settings app, then "
                'Steady, then Notifications.',
                key: const Key('checkInReminderSettingsError'),
                style: context.steadyType.body,
              ),
            ],
          ],
          if (reminder case AsyncError(:final error)) ...[
            const SizedBox(height: 8),
            Text(
              'Something went wrong: '
              '${error is Failure ? error.message : error}',
              key: const Key('checkInReminderError'),
              style: context.steadyType.body,
            ),
          ],
        ],
      ),
    );
  }
}
