// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reminder_sync.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Brings the phone's reminders in line with Steady (#211). Run at launch,
/// on every return to the app, after every check-in, and when an answer
/// arrives while Steady is running:
///
/// 1. **Saves answers given on the notification** as those days'
///    check-ins, oldest first, each on the day its notification was for.
///    Each is cleared only once saved, so a failure leaves it for next time.
///    This happens even when the reminder has since been turned off. An
///    answer given before a check-in made in the app for the same day
///    ([checkInLoggedInApp]) is dropped, never written over it.
/// 2. **Schedules the next week** ([reminderTimes]): one per day without a
///    check-in, at the set time, or none while the reminder is off. The day
///    of onboarding's check-in is asked about anyway
///    ([ReminderSettings.askAgainOn]), until it's answered again. If the
///    setting can't be read, the schedule is left as it is until the next
///    sync, rather than cancelled.
///
/// Runs one at a time: a call made while one is running runs after it, so
/// two never read the same answers.
///
/// `keepAlive`: app-scoped, like the reminder itself.

@ProviderFor(ReminderSync)
final reminderSyncProvider = ReminderSyncProvider._();

/// Brings the phone's reminders in line with Steady (#211). Run at launch,
/// on every return to the app, after every check-in, and when an answer
/// arrives while Steady is running:
///
/// 1. **Saves answers given on the notification** as those days'
///    check-ins, oldest first, each on the day its notification was for.
///    Each is cleared only once saved, so a failure leaves it for next time.
///    This happens even when the reminder has since been turned off. An
///    answer given before a check-in made in the app for the same day
///    ([checkInLoggedInApp]) is dropped, never written over it.
/// 2. **Schedules the next week** ([reminderTimes]): one per day without a
///    check-in, at the set time, or none while the reminder is off. The day
///    of onboarding's check-in is asked about anyway
///    ([ReminderSettings.askAgainOn]), until it's answered again. If the
///    setting can't be read, the schedule is left as it is until the next
///    sync, rather than cancelled.
///
/// Runs one at a time: a call made while one is running runs after it, so
/// two never read the same answers.
///
/// `keepAlive`: app-scoped, like the reminder itself.
final class ReminderSyncProvider extends $NotifierProvider<ReminderSync, void> {
  /// Brings the phone's reminders in line with Steady (#211). Run at launch,
  /// on every return to the app, after every check-in, and when an answer
  /// arrives while Steady is running:
  ///
  /// 1. **Saves answers given on the notification** as those days'
  ///    check-ins, oldest first, each on the day its notification was for.
  ///    Each is cleared only once saved, so a failure leaves it for next time.
  ///    This happens even when the reminder has since been turned off. An
  ///    answer given before a check-in made in the app for the same day
  ///    ([checkInLoggedInApp]) is dropped, never written over it.
  /// 2. **Schedules the next week** ([reminderTimes]): one per day without a
  ///    check-in, at the set time, or none while the reminder is off. The day
  ///    of onboarding's check-in is asked about anyway
  ///    ([ReminderSettings.askAgainOn]), until it's answered again. If the
  ///    setting can't be read, the schedule is left as it is until the next
  ///    sync, rather than cancelled.
  ///
  /// Runs one at a time: a call made while one is running runs after it, so
  /// two never read the same answers.
  ///
  /// `keepAlive`: app-scoped, like the reminder itself.
  ReminderSyncProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reminderSyncProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reminderSyncHash();

  @$internal
  @override
  ReminderSync create() => ReminderSync();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$reminderSyncHash() => r'220bd47596764522bc837f8e7b14264ce27afff6';

/// Brings the phone's reminders in line with Steady (#211). Run at launch,
/// on every return to the app, after every check-in, and when an answer
/// arrives while Steady is running:
///
/// 1. **Saves answers given on the notification** as those days'
///    check-ins, oldest first, each on the day its notification was for.
///    Each is cleared only once saved, so a failure leaves it for next time.
///    This happens even when the reminder has since been turned off. An
///    answer given before a check-in made in the app for the same day
///    ([checkInLoggedInApp]) is dropped, never written over it.
/// 2. **Schedules the next week** ([reminderTimes]): one per day without a
///    check-in, at the set time, or none while the reminder is off. The day
///    of onboarding's check-in is asked about anyway
///    ([ReminderSettings.askAgainOn]), until it's answered again. If the
///    setting can't be read, the schedule is left as it is until the next
///    sync, rather than cancelled.
///
/// Runs one at a time: a call made while one is running runs after it, so
/// two never read the same answers.
///
/// `keepAlive`: app-scoped, like the reminder itself.

abstract class _$ReminderSync extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
