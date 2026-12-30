import 'package:freezed_annotation/freezed_annotation.dart';

part 'reminder_settings.freezed.dart';

/// The check-in reminder's setting on this iPhone (#211): whether it's on,
/// and the local time it arrives. Changed in Settings → Check-in reminder.
///
/// Device-only: a reminder belongs to one phone, so nothing here is synced
/// (`docs/technical_decisions.md`, "A check-in reminder you answer from the
/// lock screen").
@freezed
abstract class ReminderSettings with _$ReminderSettings {
  /// Creates a setting: on or off, at [hour]:[minute] local time.
  @Assert('hour >= 0 && hour < 24', 'hour is 0 to 23')
  @Assert('minute >= 0 && minute < 60', 'minute is 0 to 59')
  const factory ReminderSettings({
    required bool enabled,
    required int hour,
    required int minute,

    /// A day (local midnight) that's asked about in the evening even though
    /// it has a check-in: the one from onboarding was only about the day so
    /// far (#512). Checking in again that day clears it.
    DateTime? askAgainOn,
  }) = _ReminderSettings;

  const ReminderSettings._();

  /// Before the person has touched it: off, at 8:30 PM. It stays off until
  /// they turn it on; nothing turns it on for them.
  static const initial = ReminderSettings(enabled: false, hour: 20, minute: 30);
}
