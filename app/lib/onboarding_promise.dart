/// Onboarding's promise, check-in (#512) and evening reminder (#403), wired
/// to the check-in and reminder features. Onboarding sees neither
/// (CLAUDE.md §5).
library;

import 'package:analytics/analytics.dart' show ReminderAnsweredFrom;
import 'package:announcements_presentation/announcements_presentation.dart'
    show announcementRepositoryProvider;
import 'package:checkin_domain/checkin_domain.dart'
    show CheckInStatus, weekPromiseMaxLength;
import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:metrics_domain/metrics_domain.dart' show weekStartFor;
import 'package:onboarding_presentation/onboarding_presentation.dart';
import 'package:reminder_domain/reminder_domain.dart';
import 'package:reminder_presentation/reminder_presentation.dart';
import 'package:steady/announcements.dart';

/// Screens 9 and 10's wiring, or `null` where there are no weekly promises.
OnboardingPromise? onboardingPromiseFor(ProviderContainer container) {
  if (!container.read(promiseSupportAvailableProvider)) return null;
  WeekPromiseControllerProvider week() => weekPromiseControllerProvider(
    weekStartFor(container.read(checkInTodayProvider)),
  );
  return OnboardingPromise(
    suggestions: PromiseCopy.suggestions,
    maxLength: weekPromiseMaxLength,
    load: () => _holding(container, week(), () async {
      try {
        return (await container.read(week().future)).current?.text;
      } on Object {
        return null;
      }
    }),
    save: (text) => _holding(container, week(), () async {
      await container.read(week().future);
      return await container.read(week().notifier).makeWeekPromise(text);
    }),
    reminder: container.read(reminderSupportAvailableProvider)
        ? _reminder(container)
        : null,
    checkIn: _checkIn(container),
  );
}

/// Today's check-in, through the same controller as Today's, so it's the
/// same save, usage event, reminder change and groups sync.
OnboardingCheckIn _checkIn(ProviderContainer container) {
  // Read at each use: midnight can pass on this screen.
  CheckInControllerProvider today() =>
      checkInControllerProvider(container.read(checkInTodayProvider));
  Future<CheckInStatus?> read(CheckInControllerProvider day) async {
    try {
      return await container.read(day.future);
    } on Object {
      return null;
    }
  }

  return OnboardingCheckIn(
    load: () {
      final day = today();
      return _holding(container, day, () => read(day));
    },
    save: (status) {
      final day = today();
      return _holding(container, day, () async {
        await read(day);
        await container.read(day.notifier).logCheckIn(status);
        final saved = container.read(day);
        if (saved is! AsyncData<CheckInStatus?> || saved.value != status) {
          return false;
        }
        container.invalidate(
          weekCardControllerProvider(
            weekCardStart(container.read(checkInTodayProvider)),
          ),
        );
        return true;
      });
    },
    label: checkInLabel,
  );
}

OnboardingReminder _reminder(ProviderContainer container) {
  final settings = reminderSettingsControllerProvider;
  return OnboardingReminder(
    readTime: () => _holding(container, settings, () async {
      ReminderSettings stored;
      try {
        stored = (await container.read(settings.future)).settings;
      } on Object {
        stored = ReminderSettings.initial;
      }
      return (hour: stored.hour, minute: stored.minute);
    }),
    turnOn: (time) => _holding(container, settings, () async {
      await _announced(container);
      await container.read(settings.future);
      final controller = container.read(settings.notifier);
      // The time first, so the first schedule is already at it.
      await controller.changeCheckInReminderTime(
        hour: time.hour,
        minute: time.minute,
      );
      await controller.turnOnCheckInReminder(
        from: ReminderAnsweredFrom.onboarding,
        // Screen 10's check-in is about today so far (#512).
        askAgainOn: container.read(checkInTodayProvider),
      );
      return container.read(settings).value?.settings.enabled ?? false;
    }),
    turnOff: () => _holding(container, settings, () async {
      await _announced(container);
      await container.read(settings.future);
      await container
          .read(settings.notifier)
          .turnOffCheckInReminder(from: ReminderAnsweredFrom.onboarding);
    }),
  );
}

/// Onboarding has just offered the promise, so Today doesn't announce it
/// again, whatever the answer was. If it can't be recorded, it shows once,
/// as it would have. (The reminder's answer is stored, which is what keeps
/// Today's card away.)
Future<void> _announced(ProviderContainer container) async {
  await container
      .read(announcementRepositoryProvider)
      .markSeen(promiseAnnouncement.id);
}

/// Runs [action] with [provider] kept alive: nothing on onboarding's screens
/// watches it, so an auto-dispose controller would go between two awaits.
Future<T> _holding<T, S>(
  ProviderContainer container,
  ProviderListenable<S> provider,
  Future<T> Function() action,
) async {
  final hold = container.listen(provider, (_, _) {}, onError: (_, _) {});
  try {
    return await action();
  } finally {
    hold.close();
  }
}
