import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reminder_domain/reminder_domain.dart';
import 'package:reminder_presentation/src/providers.dart';
import 'package:reminder_presentation/src/reminder_settings_controller.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

part 'reminder_offer_card.g.dart';

/// Whether iOS said no after "Turn on" on Today's card, until "OK". In
/// memory only: the answer itself is stored, so a relaunch shows nothing.
///
/// `keepAlive`: it has to outlive Today's rebuilds.
@Riverpod(keepAlive: true)
class ReminderOfferRefused extends _$ReminderOfferRefused {
  @override
  bool build() => false;

  /// Domain event: ReminderOfferAccepted. Asks iOS, and keeps the card up
  /// to say so if it's a no.
  Future<void> acceptReminderOffer() async {
    // Held: nothing else may be watching the auto-dispose controller.
    final hold = ref.listen(reminderSettingsControllerProvider, (_, _) {});
    try {
      await ref
          .read(reminderSettingsControllerProvider.notifier)
          .turnOnCheckInReminder(from: ReminderAnsweredFrom.today);
      final now = ref.read(reminderSettingsControllerProvider);
      state =
          !now.hasError &&
          now.value != null &&
          now.value!.permission != ReminderPermission.allowed;
    } finally {
      hold.close();
    }
  }

  /// Domain event: ReminderOfferClosed. "OK", after iOS's no.
  void closeReminderOffer() => state = false;
}

/// Whether the reminder may be offered: this person was never asked. One
/// who turned it off, anywhere, keeps it off (#396).
bool reminderNeverAnswered(WidgetRef ref) =>
    ref.watch(reminderSupportAvailableProvider) &&
    ref.watch(reminderSettingsControllerProvider).value?.answered == false;

/// Whether [ReminderOfferCard] has anything to show, so Today can leave it
/// out of its column.
bool reminderOfferShows(WidgetRef ref) =>
    reminderNeverAnswered(ref) ||
    (ref.watch(reminderSupportAvailableProvider) &&
        ref.watch(reminderOfferRefusedProvider));

/// Today's one offer of the evening reminder (#396), for people who
/// finished onboarding before it asked. "Turn on" is the only thing here
/// that shows iOS's sheet; "No thanks" is stored, so it never comes back.
class ReminderOfferCard extends ConsumerWidget {
  /// Creates the card.
  const ReminderOfferCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!reminderOfferShows(ref)) return const SizedBox.shrink();
    final refused = ref.watch(reminderOfferRefusedProvider);
    final reminder = ref.watch(reminderSettingsControllerProvider);
    final settings = reminder.value?.settings ?? ReminderSettings.initial;
    final offer = ref.read(reminderOfferRefusedProvider.notifier);
    final time = _timeText(
      settings,
      use24Hour: MediaQuery.alwaysUse24HourFormatOf(context),
    );

    return GlassCard(
      key: const Key('reminderOfferCard'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          Semantics(
            header: true,
            child: Text(
              'A reminder each evening?',
              style: context.steadyType.cardTitle,
            ),
          ),
          if (refused) ...[
            Text(
              'Notifications for Steady are off in iOS Settings, so the '
              "reminder can't arrive. You can turn it on later in Settings, "
              'under Check-in reminder.',
              key: const Key('reminderOfferRefused'),
              style: context.steadyType.body,
            ),
            SizedBox(
              height: 46,
              child: OutlineButton(
                key: const Key('reminderOfferClose'),
                onPressed: offer.closeReminderOffer,
                child: const Center(child: Text('OK')),
              ),
            ),
          ] else ...[
            Text(
              "One notification at $time, on days you haven't checked in. "
              'Press and hold it to answer without opening Steady. You can '
              'change the time in Settings.',
              style: context.steadyType.body,
            ),
            if (reminder case AsyncError(:final error))
              Text(
                'Something went wrong: '
                '${error is Failure ? error.message : error}',
                key: const Key('reminderOfferError'),
                style: context.steadyType.body,
              ),
            Row(
              spacing: 10,
              children: [
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: PrimaryButton(
                      key: const Key('reminderOfferTurnOn'),
                      onPressed: reminder.isLoading
                          ? null
                          : () => unawaited(offer.acceptReminderOffer()),
                      child: const Center(child: Text('Turn on')),
                    ),
                  ),
                ),
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: OutlineButton(
                      key: const Key('reminderOfferNoThanks'),
                      onPressed: reminder.isLoading
                          ? null
                          : () => unawaited(
                              ref
                                  .read(
                                    reminderSettingsControllerProvider.notifier,
                                  )
                                  .turnOffCheckInReminder(
                                    from: ReminderAnsweredFrom.today,
                                  ),
                            ),
                      child: const Center(child: Text('No thanks')),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// The reminder's time as this phone writes times: "8:30 PM" or "20:30".
String _timeText(ReminderSettings settings, {required bool use24Hour}) {
  final minute = settings.minute.toString().padLeft(2, '0');
  if (use24Hour) return '${settings.hour.toString().padLeft(2, '0')}:$minute';
  final hour = settings.hour % 12 == 0 ? 12 : settings.hour % 12;
  return '$hour:$minute ${settings.hour < 12 ? 'AM' : 'PM'}';
}
